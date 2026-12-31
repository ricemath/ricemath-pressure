//! The check of the user pages (`tools/check_pages.py`): the repository passes, and a page without the
//! footer fails and is named. This is a test of the repository: it is not in the package.

use std::fs;
use std::path::Path;
use std::process::{Command, Output};

fn run(script: &Path) -> Option<Output> {
    Command::new("python3").arg("-I").arg(script).output().ok()
}

#[test]
fn repository_pages_pass() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let Some(out) = run(&root.join("tools/check_pages.py")) else {
        eprintln!("python3 not found: test skipped");
        return;
    };
    let text = String::from_utf8_lossy(&out.stdout);
    assert!(
        out.status.success(),
        "{}",
        String::from_utf8_lossy(&out.stderr)
    );
    assert!(text.starts_with("user pages: ok"), "{text}");
}

#[test]
fn page_without_footer_fails_and_is_named() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let dir = std::env::temp_dir().join(format!("user-pages-{}", std::process::id()));
    fs::create_dir_all(dir.join("tools")).expect("make folder");
    fs::copy(
        root.join("tools/check_pages.py"),
        dir.join("tools/check_pages.py"),
    )
    .expect("copy");
    fs::write(
        dir.join("README.md"),
        "# x\n\n**Languages:** none\n\n## Release notes\n",
    )
    .expect("write");
    let Some(out) = run(&dir.join("tools/check_pages.py")) else {
        eprintln!("python3 not found: test skipped");
        return;
    };
    let err = String::from_utf8_lossy(&out.stderr).to_string();
    drop(fs::remove_dir_all(&dir));
    assert!(
        !out.status.success(),
        "the check passed a page without the footer"
    );
    assert!(err.contains("README.md: missing: justanyone.com"), "{err}");
}

#[test]
fn language_pages_keep_build_work_in_final_technical_notes() {
    // Given a language page, when read outside examples and technical notes, then only user text remains.
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    for name in ["ada/README.md", "docs/c-api.md", "wasm/js/README.md"] {
        let text = fs::read_to_string(root.join(name)).expect("read language page");
        let mut in_code = false;
        let mut in_notes = false;
        let mut footer = false;
        for line in text.lines() {
            let trimmed = line.trim_start();
            if trimmed.starts_with("```") {
                in_code = !in_code;
                continue;
            }
            if in_code {
                continue;
            }
            let lower = line.to_ascii_lowercase();
            assert!(!lower.contains("(owner steps)"), "{name}: {line}");
            if let Some(heading) = line.strip_prefix("## ") {
                assert!(!in_notes, "{name}: section after technical notes: {line}");
                assert!(
                    !["status", "lint and tests", "lint", "tests", "test"]
                        .contains(&heading.to_ascii_lowercase().as_str()),
                    "{name}: {line}"
                );
                in_notes = heading == "Technical notes";
            }
            if line == "---" {
                assert!(in_notes, "{name}: footer before technical notes");
                footer = true;
            }
            if !in_notes {
                for phrase in [
                    "the gate",
                    "gate.sh",
                    "gate green",
                    "owner step",
                    "owner check",
                    "the owner",
                    "owner decision",
                    "later task",
                    "later row",
                    "(d54)",
                    "(d55)",
                ] {
                    assert!(!lower.contains(phrase), "{name}: {line}");
                }
            }
        }
        assert!(
            in_notes && footer,
            "{name}: missing technical notes or footer"
        );
        let (_, after_copyright) = text.rsplit_once("at your option.").expect("licence footer");
        assert_eq!(after_copyright.trim(), "<!-- user-page -->", "{name}");
    }
}

#[test]
fn pressure_page_explains_calls_and_shows_drawings() {
    // Given the function page, when users follow its guide, then each listed call has a linked explanation.
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let page =
        fs::read_to_string(root.join("docs/pages/functions.md")).expect("read function page");
    for heading in [
        "In plain words",
        "Words to know",
        "How the parts fit together",
    ] {
        assert!(
            page.contains(&format!("## {heading}\n")),
            "missing {heading}"
        );
    }
    for label in ["What you can do with it:", "Who uses it:", "Main topics:"] {
        assert!(page.contains(&format!("**{label}**")), "missing {label}");
    }
    for line in page.lines().filter(|line| line.starts_with("| `")) {
        let cell = line.split('|').nth(1).expect("function cell");
        for (index, code) in cell.split('`').enumerate() {
            if index % 2 == 0 {
                continue;
            }
            let Some((name, _)) = code.split_once('(') else {
                continue;
            };
            let heading = format!("### `{name}`\n");
            let (_, rest) = page
                .split_once(&heading)
                .unwrap_or_else(|| panic!("missing {name}"));
            let body = rest.split("\n##").next().expect("section body");
            assert!(
                body.contains("**How it fits:**"),
                "{name}: missing relationship"
            );
            assert!(body.contains("](#"), "{name}: missing function link");
            assert!(
                body.contains("https://en.wikipedia.org/wiki/"),
                "{name}: missing method link"
            );
        }
    }
    let mut drawings = 0;
    for line in page.lines().filter(|line| line.starts_with("![")) {
        let (alt, rest) = line
            .strip_prefix("![")
            .expect("image")
            .split_once("](../images/")
            .expect("local image");
        assert!(!alt.trim().is_empty(), "empty alternative text");
        let name = rest.strip_suffix(')').expect("image end");
        assert!(
            Path::new(name)
                .extension()
                .is_some_and(|ext| ext.eq_ignore_ascii_case("svg"))
                && !name.contains('/'),
            "SVG file name"
        );
        let svg = fs::read_to_string(root.join("docs/images").join(name)).expect("read drawing");
        assert!(svg.len() <= 40 * 1024, "drawing too large");
        assert!(
            svg.contains("<title>") && svg.contains("<desc>"),
            "accessible drawing"
        );
        assert!(
            !svg.contains("<script") && !svg.contains("href="),
            "self-contained drawing"
        );
        drawings += 1;
    }
    assert!((1..=4).contains(&drawings), "expected one to four drawings");
}
