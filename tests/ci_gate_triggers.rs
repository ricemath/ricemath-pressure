//! The gate workflow `.github/workflows/ci.yml` starts for shared branches, tags and pull requests only,
//! and a run of a release branch or a tag is never cancelled by a newer one.
//! This is a test of the repository: it is not in the package.

use std::fs;
use std::path::Path;

fn ci() -> String {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    fs::read_to_string(root.join(".github/workflows/ci.yml")).expect("ci.yml")
}

/// The items of the flow list that follows `key` on the line that starts with it.
fn list_after(text: &str, key: &str) -> Vec<String> {
    let line = text
        .lines()
        .find(|l| l.trim_start().starts_with(key))
        .unwrap_or_else(|| panic!("no line {key}"));
    let open = line.find('[').expect("list open");
    let close = line.find(']').expect("list close");
    line[open + 1..close]
        .split(',')
        .map(|s| s.trim().trim_matches('\'').trim_matches('"').to_string())
        .collect()
}

/// Glob of GitHub filters: `*` stays in one path part, `**` may cross `/`.
fn glob(p: &[u8], s: &[u8]) -> bool {
    if p.is_empty() {
        return s.is_empty();
    }
    if p.starts_with(b"**") {
        return (0..=s.len()).any(|k| glob(&p[2..], &s[k..]));
    }
    if p[0] == b'*' {
        let limit = s.iter().position(|&c| c == b'/').unwrap_or(s.len());
        return (0..=limit).any(|k| glob(&p[1..], &s[k..]));
    }
    !s.is_empty() && p[0] == s[0] && glob(&p[1..], &s[1..])
}

fn push_starts_gate(text: &str, git_ref: &str) -> bool {
    if let Some(name) = git_ref.strip_prefix("refs/heads/") {
        list_after(text, "branches:")
            .iter()
            .any(|pat| glob(pat.as_bytes(), name.as_bytes()))
    } else if let Some(name) = git_ref.strip_prefix("refs/tags/") {
        list_after(text, "tags:")
            .iter()
            .any(|pat| glob(pat.as_bytes(), name.as_bytes()))
    } else {
        false
    }
}

#[test]
fn push_of_a_task_branch_starts_no_gate() {
    let text = ci();
    assert!(!push_starts_gate(&text, "refs/heads/task/x"));
    assert!(!push_starts_gate(
        &text,
        "refs/heads/task/press-x-20261226-x"
    ));
    assert!(!push_starts_gate(&text, "refs/heads/feature/y"));
}

#[test]
fn main_dev_release_and_tags_start_the_gate() {
    let text = ci();
    assert!(push_starts_gate(&text, "refs/heads/main"));
    assert!(push_starts_gate(&text, "refs/heads/dev-001"));
    assert!(push_starts_gate(&text, "refs/heads/release/1.0"));
    assert!(push_starts_gate(&text, "refs/heads/release/1.0/rc"));
    assert!(push_starts_gate(&text, "refs/tags/v1.0.0"));
    assert!(push_starts_gate(&text, "refs/tags/c-v1.0.0"));
}

#[test]
fn pull_requests_keep_the_gate_without_a_filter() {
    let text = ci();
    let pr = text
        .lines()
        .position(|l| l.trim_start().starts_with("pull_request:"))
        .expect("pull_request key");
    let line = text.lines().nth(pr).unwrap();
    assert_eq!(line.trim(), "pull_request:");
}

/// The expression of `cancel-in-progress` as a function of the ref.
fn cancel_for(git_ref: &str) -> bool {
    !git_ref.starts_with("refs/tags/") && !git_ref.starts_with("refs/heads/release/")
}

#[test]
fn a_release_run_or_a_tag_run_is_never_cancelled() {
    let text = ci();
    assert!(text.contains("group: gate-${{ github.ref }}"));
    let line = text
        .lines()
        .find(|l| l.trim_start().starts_with("cancel-in-progress:"))
        .expect("cancel-in-progress");
    assert!(line.contains("!startsWith(github.ref, 'refs/tags/')"));
    assert!(line.contains("!startsWith(github.ref, 'refs/heads/release/')"));
    assert!(!cancel_for("refs/heads/release/1.0"));
    assert!(!cancel_for("refs/tags/v1.0.0"));
    assert!(cancel_for("refs/heads/dev-001"));
    assert!(cancel_for("refs/heads/task/x"));
}

#[test]
fn the_glob_matcher_follows_github_rules() {
    assert!(glob(b"dev-*", b"dev-001"));
    assert!(!glob(b"dev-*", b"dev-001/x"));
    assert!(glob(b"release/**", b"release/1/rc"));
    assert!(!glob(b"main", b"main2"));
}

#[test]
fn gate_runs_in_shared_image_after_fetch_setup() {
    let text = ci();
    assert!(text.contains("permissions:\n  contents: read"));
    assert!(text.contains("runs-on: ubuntu-24.04"));
    assert!(text.contains(
        "image: ghcr.io/ricemath/ricemath-gate@sha256:228e761ebd0252ddda32759ecacd9cf058e94b2e3def95fdd3ce17352bf61bed"
    ));
    assert!(text.contains("actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1"));
    let setup = text
        .find("bash .github/workflows/gate-setup.sh")
        .expect("setup step");
    let gate = text.find("run: tools/gate.sh").expect("gate step");
    assert!(setup < gate);
    let script = Path::new(env!("CARGO_MANIFEST_DIR")).join(".github/workflows/gate-setup.sh");
    let script = fs::read_to_string(script).expect("gate setup script");
    assert!(script.contains("git ls-files '*Cargo.lock'"));
    assert!(script.contains("cargo fetch --locked --manifest-path \"$folder/Cargo.toml\""));
}
