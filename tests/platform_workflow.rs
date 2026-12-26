//! The Alpine job and the emulated job of platform-tests.yml: the .crate search runs with
//! globbing on (the script turns it off only around the split of `EXTRA_ARGS`), and the QEMU
//! handler step comes before the test step. This is a test of the repository: it reads .github/.
#![cfg(test)]

use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

const SEARCH_END: &str = "mkdir -p /tmp/unpacked";

fn workflow() -> String {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    fs::read_to_string(root.join(".github/workflows/platform-tests.yml"))
        .unwrap_or_else(|e| panic!("platform-tests.yml: {e}"))
}

/// The text of a job: from its header line to the next job header.
fn job(text: &str, name: &str) -> String {
    let head = format!("\n  {name}:\n");
    let start = text
        .find(&head)
        .unwrap_or_else(|| panic!("job {name} missing"));
    let rest = &text[start + head.len()..];
    let end = rest.find("\n\n  ").unwrap_or(rest.len());
    rest[..end].to_string()
}

/// The lines of the Alpine script that find the .crate file: from the last `set +f` before
/// the `pkg_root=` line, up to (not including) the unpacking line.
fn alpine_find_snippet(text: &str) -> String {
    let body = job(text, "musl");
    let pkg = body
        .find("pkg_root=")
        .expect("pkg_root line in the Alpine job");
    let before = &body[..pkg];
    let set_on = before
        .rfind("set +f")
        .expect("the Alpine job turns globbing on before the .crate search");
    let from = before[..set_on].rfind('\n').map_or(0, |i| i + 1);
    let rest = &body[pkg..];
    let end = rest
        .find(SEARCH_END)
        .expect("the Alpine job unpacks the .crate file");
    let snippet = &body[from..pkg + end];
    snippet
        .lines()
        .map(str::trim_start)
        .collect::<Vec<_>>()
        .join("\n")
}

fn scratch_dir(tag: &str) -> PathBuf {
    let nanos = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map_or(0, |d| d.as_nanos());
    let dir = std::env::temp_dir().join(format!(
        "platform-workflow-{tag}-{}-{nanos}",
        std::process::id()
    ));
    fs::create_dir_all(dir.join("target/package")).expect("create scratch folder");
    dir
}

/// Runs the find snippet in a folder holding `count` .crate files; returns the exit status.
fn run_find(count: usize) -> i32 {
    let dir = scratch_dir(&format!("count{count}"));
    for i in 0..count {
        let name = format!("ricemath-pressure-0.0.{i}.crate");
        fs::write(dir.join("target/package").join(name), b"x").expect("write .crate");
    }
    let script = alpine_find_snippet(&workflow());
    let status = Command::new("sh")
        .arg("-eu")
        .arg("-c")
        .arg(&script)
        .current_dir(&dir)
        .env("CRATE_NAME", "ricemath-pressure")
        .env_remove("CARGO_TARGET_DIR")
        .status()
        .expect("run sh");
    let _ = fs::remove_dir_all(&dir);
    status.code().expect("exit code")
}

#[test]
fn alpine_finds_one_crate_file_with_globbing_on() {
    assert_eq!(run_find(1), 0);
}

#[test]
fn alpine_fails_with_no_crate_file() {
    assert_eq!(run_find(0), 1);
}

#[test]
fn alpine_fails_with_two_crate_files() {
    assert_eq!(run_find(2), 1);
}

#[test]
fn alpine_split_of_extra_args_is_the_only_place_with_globbing_off() {
    let body = job(&workflow(), "musl");
    let off = body.matches("set -f").count();
    assert_eq!(
        off, 2,
        "set -f must be used only for the two splits of EXTRA_ARGS"
    );
    for line in body
        .lines()
        .filter(|l| l.trim_start().starts_with("set -f"))
    {
        let next = body
            .split_once(line)
            .map_or("", |(_, rest)| rest.trim_start_matches('\n').trim_start());
        assert!(
            next.starts_with("set -- $EXTRA_ARGS"),
            "{line} is not followed by the split"
        );
    }
}

#[test]
fn emulator_step_comes_before_the_version_check_and_the_test_step() {
    let body = job(&workflow(), "emulated");
    let install = body
        .find("tonistiigi/binfmt --install all")
        .expect("emulator install step");
    let version = body
        .find("tonistiigi/binfmt --version")
        .expect("emulator version step");
    let test = body.find("cross test").expect("cross test step");
    assert!(
        install < version,
        "install must come before the version check"
    );
    assert!(
        version < test,
        "version check must come before the test step"
    );
    assert!(
        body.contains("-lt 8"),
        "the version check must fail below major 8"
    );
}
