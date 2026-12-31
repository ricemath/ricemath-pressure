//! Tests of `tools/check_language_functions.py` in a temporary tree (one gap file for each language).

use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

/// The unpacked crate has no tools folder and may have no python3: the tests then skip.
fn available() -> bool {
    let here = Path::new(env!("CARGO_MANIFEST_DIR"));
    here.join("tools/check_language_functions.py").is_file()
        && Command::new("python3").arg("-V").output().is_ok()
}

fn tree(name: &str) -> PathBuf {
    let root = std::env::temp_dir().join(format!("rm_parity_{name}_{}", std::process::id()));
    let _ = fs::remove_dir_all(&root);
    fs::create_dir_all(root.join("tools")).unwrap();
    fs::create_dir_all(root.join("capi/include")).unwrap();
    let here = Path::new(env!("CARGO_MANIFEST_DIR"));
    fs::copy(
        here.join("tools/check_language_functions.py"),
        root.join("tools/check_language_functions.py"),
    )
    .unwrap();
    let header = "int rm_demo_alpha(void);\nint rm_demo_beta(void);\nint rm_demo_gamma(void);\nint rm_demo_delta(void);\n";
    fs::write(root.join("capi/include/ricemath_demo.h"), header).unwrap();
    for lang in ["go", "java"] {
        fs::create_dir_all(root.join(lang)).unwrap();
        fs::write(root.join(lang).join("x.txt"), "").unwrap();
    }
    fs::write(root.join("go/a.go"), "alpha beta").unwrap();
    fs::write(root.join("java/A.java"), "alpha beta").unwrap();
    root
}

fn run(root: &Path, args: &[&str]) -> (bool, String) {
    let out = Command::new("python3")
        .arg("-I")
        .arg(root.join("tools/check_language_functions.py"))
        .args(args)
        .current_dir(root)
        .output()
        .unwrap();
    let text = format!(
        "{}{}",
        String::from_utf8_lossy(&out.stdout),
        String::from_utf8_lossy(&out.stderr)
    );
    (out.status.success(), text)
}

fn gaps(root: &Path, lang: &str, names: &[&str]) {
    let dir = root.join("tools/language_gaps");
    fs::create_dir_all(&dir).unwrap();
    let mut text = String::from(
        "# Functions of the C header that this language does not have yet. Write them; add no line.\n",
    );
    for n in names {
        text.push_str(n);
        text.push('\n');
    }
    fs::write(dir.join(format!("{lang}.txt")), text).unwrap();
}

fn read(root: &Path, lang: &str) -> String {
    fs::read_to_string(root.join(format!("tools/language_gaps/{lang}.txt"))).unwrap_or_default()
}

#[test]
fn write_makes_the_folder_and_then_adds_no_line() {
    if !available() {
        return;
    }
    let root = tree("make");
    assert!(!run(&root, &[]).0, "absent functions must be an error");
    let (ok, text) = run(&root, &["--write"]);
    assert!(ok, "{text}");
    assert!(read(&root, "go").contains("gamma") && read(&root, "java").contains("delta"));
    fs::write(root.join("go/c.go"), "gamma").unwrap();
    gaps(&root, "java", &["gamma"]); // delta is not in the list: --write must not add it
    run(&root, &["--write"]);
    assert_eq!(
        read(&root, "java").lines().count(),
        2,
        "{}",
        read(&root, "java")
    );
    assert!(!read(&root, "java").contains("delta"));
}

#[test]
fn a_function_that_is_there_is_taken_out_of_its_language_only() {
    if !available() {
        return;
    }
    let root = tree("there");
    fs::write(root.join("go/b.go"), "gamma delta").unwrap();
    fs::write(root.join("java/B.java"), "").unwrap();
    gaps(&root, "go", &["alpha", "gamma"]);
    gaps(&root, "java", &["gamma", "delta"]);
    let java_before = read(&root, "java");
    let (ok, text) = run(&root, &[]);
    assert!(
        !ok && text.contains("go: gamma is there: run --write"),
        "{text}"
    );
    let (ok, text) = run(&root, &["--write"]);
    assert!(!ok || text.contains("languages: good"), "{text}");
    assert!(
        !root.join("tools/language_gaps/go.txt").exists(),
        "an empty list has no file"
    );
    assert_eq!(
        read(&root, "java"),
        java_before,
        "the other file keeps its bytes"
    );
}

#[test]
fn wrong_file_name_and_old_single_file_are_errors() {
    if !available() {
        return;
    }
    let root = tree("wrong");
    fs::write(root.join("java/B.java"), "gamma delta").unwrap();
    fs::write(root.join("go/b.go"), "gamma delta").unwrap();
    assert!(run(&root, &[]).0);
    gaps(&root, "klingon", &["alpha"]);
    let (ok, text) = run(&root, &[]);
    assert!(
        !ok && text.contains("klingon.txt") && text.contains("--write"),
        "{text}"
    );
    fs::remove_file(root.join("tools/language_gaps/klingon.txt")).unwrap();
    fs::write(root.join("tools/language_gaps.txt"), "alpha: go\n").unwrap();
    let (ok, text) = run(&root, &[]);
    assert!(
        !ok && text.contains("language_gaps.txt") && text.contains("--write"),
        "{text}"
    );
}

fn git(root: &Path, args: &[&str]) -> Option<(bool, String)> {
    let out = Command::new("git")
        .args(args)
        .current_dir(root)
        .output()
        .ok()?;
    Some((
        out.status.success(),
        String::from_utf8_lossy(&out.stderr).into_owned(),
    ))
}

#[test]
fn two_branches_with_the_same_function_in_two_languages_merge() {
    if !available() {
        return;
    }
    if git(Path::new("."), &["--version"]).is_none() {
        return;
    }
    let root = tree("merge");
    gaps(&root, "go", &["alpha", "beta"]);
    gaps(&root, "java", &["alpha", "beta"]);
    fs::remove_file(root.join("go/a.go")).unwrap();
    fs::remove_file(root.join("java/A.java")).unwrap();
    let cfg = ["-c", "user.name=t", "-c", "user.email=t@example.org"];
    let g = |a: &[&str]| {
        let all: Vec<&str> = cfg.iter().copied().chain(a.iter().copied()).collect();
        let r = git(&root, &all).unwrap();
        assert!(r.0, "{a:?}: {}", r.1);
    };
    g(&["init", "-q", "-b", "base"]);
    g(&["add", "-A"]);
    g(&["commit", "-q", "-m", "base"]);
    for (branch, lang, file) in [("one", "go", "go/a.go"), ("two", "java", "java/A.java")] {
        g(&["checkout", "-q", "-b", branch, "base"]);
        fs::write(root.join(file), "alpha beta").unwrap();
        run(&root, &["--write"]);
        assert!(
            !root
                .join(format!("tools/language_gaps/{lang}.txt"))
                .exists()
        );
        g(&["add", "-A"]);
        g(&["commit", "-q", "-m", branch]);
    }
    g(&["merge", "-q", "--no-edit", "one"]);
    assert!(!root.join("tools/language_gaps/go.txt").exists());
    assert!(!root.join("tools/language_gaps/java.txt").exists());
}
