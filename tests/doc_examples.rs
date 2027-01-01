//! Guide examples are programs, and their printed results must match the page.

use std::fs;
use std::io::Write;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

fn repository() -> Option<PathBuf> {
    let root = PathBuf::from(env!("CARGO_MANIFEST_DIR"));
    if !root.join("docs").is_dir() {
        eprintln!("guide examples: docs/ absent from crate package; skipped");
        return None;
    }
    Some(root)
}

#[test]
fn index_links_at_least_four_complete_guides() {
    // Given the index, when its links are read, then at least four complete guides exist.
    let Some(root) = repository() else { return };
    let index = fs::read_to_string(root.join("docs/guide/index.md")).expect("guide index");
    let guides: Vec<_> = index
        .split("](")
        .skip(1)
        .filter_map(|part| part.split_once(')'))
        .map(|(target, _)| target)
        .filter(|target| {
            Path::new(target)
                .extension()
                .is_some_and(|ext| ext.eq_ignore_ascii_case("md"))
                && !target.contains('/')
        })
        .collect::<std::collections::BTreeSet<_>>()
        .into_iter()
        .collect();
    assert!(
        (4..=8).contains(&guides.len()),
        "index needs four to eight guides"
    );
    assert!(index.contains("## Which function do I need?"));
    assert!(index.contains("](numbers-with-an-uncertainty.md)"));
    let readme = fs::read_to_string(root.join("README.md")).expect("README");
    let install = readme.find("## Install").expect("install heading");
    let link = readme
        .find("](docs/guide/index.md)")
        .expect("README guide link");
    assert!(link > install, "guide link follows Install");
    for guide in guides {
        let text = fs::read_to_string(root.join("docs/guide").join(guide)).expect("linked guide");
        for required in [
            "```rust\n",
            "fn main()",
            "```python\n",
            "```text\n# output\n",
            "| Input |",
            "## Errors",
            "## Pitfalls",
        ] {
            assert!(text.contains(required), "{guide}: missing {required}");
        }
    }
}

#[derive(Clone, Debug)]
struct Example {
    language: String,
    code: String,
    expected: String,
}

fn examples(text: &str) -> Vec<Example> {
    let mut lines = text.lines();
    let mut result = Vec::new();
    while let Some(line) = lines.next() {
        let Some(language) = line.strip_prefix("```") else {
            continue;
        };
        assert!(
            [
                "rust",
                "python",
                "c",
                "go",
                "php",
                "java",
                "kotlin",
                "csharp",
                "vb",
                "swift",
                "js",
                "r",
                "matlab",
                "fortran",
                "perl",
                "ada",
                "cobol",
                "excel",
                "excel-xll"
            ]
            .contains(&language),
            "unsupported block: {line}"
        );
        let code: Vec<_> = lines.by_ref().take_while(|line| *line != "```").collect();
        assert_eq!(
            lines.by_ref().find(|line| !line.is_empty()),
            Some("```text")
        );
        assert_eq!(lines.next(), Some("# output"));
        let output: Vec<_> = lines.by_ref().take_while(|line| *line != "```").collect();
        assert!(!output.is_empty(), "every example needs its printed result");
        result.push(Example {
            language: language.to_owned(),
            code: code.join("\n"),
            expected: output.join("\n") + "\n",
        });
    }
    result
}

fn libraries(folder: &Path, found: &mut Vec<PathBuf>) {
    for entry in fs::read_dir(folder).expect("compiled library folder") {
        let path = entry.expect("compiled library entry").path();
        if path.is_dir() && path.file_name().is_some_and(|name| name != "incremental") {
            libraries(&path, found);
        } else if path.extension().is_some_and(|ext| ext == "rlib") {
            found.push(path);
        }
    }
}

fn rust_program(code: &str, folder: &Path) -> Command {
    let exe = std::env::current_exe().expect("test executable");
    let profile = exe
        .ancestors()
        .find(|path| {
            path.file_name()
                .is_some_and(|name| name == "debug" || name == "release")
        })
        .expect("Cargo profile folder");
    let mut libs = Vec::new();
    libraries(profile, &mut libs);
    let library = libs
        .iter()
        .filter(|path| {
            path.file_name()
                .is_some_and(|name| name.to_string_lossy().starts_with("libricemath_pressure-"))
        })
        .max_by_key(|path| fs::metadata(path).and_then(|meta| meta.modified()).ok())
        .expect("compiled ricemath_pressure library");
    let source = folder.join("example.rs");
    let binary = folder.join("example");
    fs::write(&source, code).expect("example source");
    let mut compiler = Command::new("rustc");
    compiler
        .arg("--edition=2024")
        .arg(&source)
        .arg("--extern")
        .arg(format!("ricemath_pressure={}", library.display()))
        .arg("-o")
        .arg(&binary);
    for lib in &libs {
        compiler.arg("-L").arg(format!(
            "dependency={}",
            lib.parent().expect("library parent").display()
        ));
    }
    let output = compiler.output().expect("compile Rust example");
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
    Command::new(binary)
}

fn check_example(root: &Path, example: &Example, folder: &Path) -> Result<(), String> {
    let mut command = if example.language == "rust" {
        rust_program(&example.code, folder)
    } else {
        // Python examples need the C library even when no other example test runs.
        static PREPARE: std::sync::Once = std::sync::Once::new();
        PREPARE.call_once(|| {
            let output = Command::new("python3")
                .args(["-I", "-c"])
                .arg(
                    "import os, sys; sys.path.insert(0, sys.argv[1]); \
                     from uncertainty_examples import prepare; prepare('python', os.environ.copy())",
                )
                .arg(root.join("tools"))
                .current_dir(root)
                .output()
                .expect("prepare Python guide library");
            assert!(
                output.status.success(),
                "{}",
                String::from_utf8_lossy(&output.stderr)
            );
        });
        let mut command = Command::new("python3");
        command
            .arg("-I")
            .arg("-c")
            .arg(
                "import os, sys; sys.path.insert(0, sys.argv[1]); \
             [os.environ.pop(k) for k in list(os.environ) if k.startswith('RICEMATH_')]; \
             exec(sys.argv[2])",
            )
            .arg(root.join("python"))
            .arg(&example.code);
        command
    };
    let output = command
        .current_dir(folder)
        .output()
        .expect("run guide example");
    if !output.status.success() {
        return Err(String::from_utf8_lossy(&output.stderr).into_owned());
    }
    let actual = String::from_utf8_lossy(&output.stdout);
    if actual != example.expected {
        return Err(format!("got {actual:?}, expected {:?}", example.expected));
    }
    Ok(())
}

#[test]
fn every_guide_program_matches_its_printed_result() {
    // Given each guide, when its Rust and Python programs run, then their printed results match.
    let Some(root) = repository() else { return };
    let folder = std::env::temp_dir().join(format!("pressure-guides-{}", std::process::id()));
    fs::create_dir_all(&folder).expect("example folder");
    for entry in fs::read_dir(root.join("docs/guide")).expect("guide folder") {
        let path = entry.expect("guide entry").path();
        if path.extension().is_none_or(|ext| ext != "md") {
            continue;
        }
        let text = fs::read_to_string(&path).expect("guide page");
        for example in examples(&text)
            .into_iter()
            .filter(|example| ["rust", "python"].contains(&example.language.as_str()))
        {
            assert_eq!(
                check_example(&root, &example, &folder),
                Ok(()),
                "{} ({})",
                path.display(),
                example.language
            );
        }
    }
}

#[test]
fn wrong_guide_results_fail_for_both_languages() {
    // Given a wrong result, when the gate runs this test, then each language check rejects it.
    let Some(root) = repository() else { return };
    let folder = std::env::temp_dir().join(format!("pressure-guides-wrong-{}", std::process::id()));
    fs::create_dir_all(&folder).expect("example folder");
    let page = fs::read_to_string(root.join("docs/guide/size-a-cylinder-wall.md")).expect("guide");
    let mut checked = Vec::new();
    for mut example in examples(&page) {
        let first_digit = example
            .expected
            .find(|ch: char| ch.is_ascii_digit())
            .expect("numeric result");
        let digit = example
            .expected
            .get(first_digit..=first_digit)
            .expect("digit");
        let wrong = if digit == "9" { "0" } else { "9" };
        example
            .expected
            .replace_range(first_digit..=first_digit, wrong);
        let result = check_example(&root, &example, &folder);
        assert!(
            result.is_err_and(|error| error.starts_with("got ")),
            "must fail on result mismatch"
        );
        checked.push(example.language);
    }
    assert_eq!(checked, ["rust", "python"]);
}

#[test]
fn uncertainty_guide_starts_plain_and_explains_std_dev() {
    // Given a new reader, when the first two sections are read, then plain calls and std_dev are explained.
    let Some(root) = repository() else { return };
    let page = fs::read_to_string(root.join("docs/guide/numbers-with-an-uncertainty.md"))
        .expect("canonical uncertainty guide");
    let headings: Vec<_> = page
        .lines()
        .filter(|line| line.starts_with("## "))
        .collect();
    assert_eq!(
        headings.get(1),
        Some(&"## Without uncertainty nothing changes")
    );
    let first = page
        .split("## Without uncertainty nothing changes")
        .next()
        .expect("first section");
    assert!(first.contains("cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85)"));
    assert!(first.contains("standard deviation"));
    assert!(first.contains("std_dev"));
    assert!(page.contains("std_dev` 0"));
    assert!(page.contains("first order"));
    assert!(page.contains("correlation"));
    for path in ["README.md", "docs/pages/functions.md"] {
        let text = fs::read_to_string(root.join(path)).expect("linked user page");
        assert!(text.contains("numbers-with-an-uncertainty.md"), "{path}");
    }
}

fn language_example(language: &str) {
    let Some(root) = repository() else { return };
    let page = fs::read_to_string(root.join("docs/guide/numbers-with-an-uncertainty.md"))
        .expect("canonical guide");
    let snippets: Vec<_> = examples(&page)
        .into_iter()
        .filter(|example| example.language == language)
        .collect();
    assert!(!snippets.is_empty(), "missing example: {language}");
    for example in snippets {
        let mut child = Command::new("python3")
            .arg("-I")
            .arg(root.join("tools/uncertainty_examples.py"))
            .arg(language)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::piped())
            .spawn()
            .expect("language runner");
        child
            .stdin
            .take()
            .expect("snippet stdin")
            .write_all(example.code.as_bytes())
            .expect("send example");
        let output = child.wait_with_output().expect("example result");
        assert!(
            output.status.success(),
            "{language}: {}",
            String::from_utf8_lossy(&output.stderr)
        );
        assert_eq!(
            String::from_utf8_lossy(&output.stdout),
            example.expected,
            "{language}"
        );
    }
}

macro_rules! language_tests {
    ($($name:ident => $language:literal),+ $(,)?) => {
        $(#[test]
        fn $name() {
            // Given a language example, when executed, then its output matches the guide.
            language_example($language);
        })+
    };
}

language_tests! {
    uncertainty_c => "c", uncertainty_go => "go", uncertainty_php => "php",
    uncertainty_java => "java", uncertainty_kotlin => "kotlin",
    uncertainty_csharp => "csharp", uncertainty_vb => "vb", uncertainty_swift => "swift",
    uncertainty_js => "js", uncertainty_r => "r", uncertainty_matlab => "matlab",
    uncertainty_fortran => "fortran", uncertainty_perl => "perl", uncertainty_ada => "ada",
    uncertainty_cobol => "cobol", uncertainty_excel => "excel", uncertainty_xll => "excel-xll",
}
