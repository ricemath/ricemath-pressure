//! The publish job of `.github/workflows/wheels.yml`: it needs the wheel job, runs only for a tag
//! py-v<version>, uses the environment pypi, and is the only job with id-token: write. The version
//! step ends with an error for a wheel of another version than the tag.
//! This is a test of the repository: it is not in the package.

use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

fn read(path: &str) -> String {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    fs::read_to_string(root.join(path)).unwrap_or_else(|e| panic!("{path}: {e}"))
}

fn wheels() -> String {
    read(".github/workflows/wheels.yml")
}

/// The text of the job publish: from its header line to the end (publish is the last job).
fn publish_job(text: &str) -> &str {
    let start = text.find("\n  publish:\n").expect("job publish") + 1;
    &text[start..]
}

/// The lines of the run script of the version step, without their indentation.
fn version_script(text: &str) -> String {
    let job = publish_job(text);
    let at = job
        .find("name: The version of each wheel is the version of the tag")
        .expect("version step");
    let mut lines = job[at..].lines();
    lines.find(|l| l.trim() == "run: |").expect("run block");
    let mut script = String::new();
    for line in lines {
        if line.trim().is_empty() {
            script.push('\n');
            continue;
        }
        if !line.starts_with("          ") {
            break;
        }
        script.push_str(line.trim_start());
        script.push('\n');
    }
    script
}

#[test]
fn publish_needs_the_wheel_job_and_runs_only_for_a_py_v_tag() {
    let text = wheels();
    let job = publish_job(&text);
    assert!(job.contains("\n    needs: platform-wheels\n"), "needs");
    assert!(
        job.contains("\n    if: startsWith(github.ref, 'refs/tags/py-v')\n"),
        "tag condition"
    );
    assert!(job.contains("\n    environment: pypi\n"), "environment");
    assert!(text.contains("\n    tags: ['py-v*']\n"), "push tag filter");
    assert!(
        text.contains("\n  workflow_dispatch:\n"),
        "manual run stays"
    );
}

#[test]
fn only_publish_has_id_token_write() {
    let text = wheels();
    let job = publish_job(&text);
    assert_eq!(text.matches("id-token: write").count(), 1);
    assert!(job.contains("id-token: write"));
}

#[test]
fn a_manual_run_does_not_start_publish() {
    // The condition is a plain prefix test on github.ref: a branch or a manual run never matches.
    let text = wheels();
    let job = publish_job(&text);
    assert!(job.contains("startsWith(github.ref, 'refs/tags/py-v')"));
    for reference in ["refs/heads/dev-001", "refs/heads/main", "refs/tags/v0.1.0"] {
        assert!(!reference.starts_with("refs/tags/py-v"), "{reference}");
    }
}

#[test]
fn wheel_of_another_version_ends_the_version_step_with_an_error() {
    let script = version_script(&wheels());
    assert!(script.contains("test -n"), "script read: {script}");
    let base: PathBuf = std::env::temp_dir().join(format!(
        "wheels-publish-{}-{}",
        std::process::id(),
        std::time::SystemTime::now()
            .duration_since(std::time::UNIX_EPOCH)
            .map_or(0, |d| d.as_nanos())
    ));
    let dist = base.join("dist");
    fs::create_dir_all(&dist).expect("temp dist");
    let run = |wheel: &str| -> bool {
        let _ = fs::remove_dir_all(&dist);
        fs::create_dir_all(&dist).expect("temp dist");
        fs::write(dist.join(wheel), b"").expect("temp wheel");
        Command::new("sh")
            .arg("-c")
            .arg(&script)
            .current_dir(&base)
            .env("GITHUB_REF_NAME", "py-v0.1.0")
            .status()
            .expect("sh")
            .success()
    };
    let ok = run("pyrmathpressure-0.1.0-py3-none-manylinux_2_17_x86_64.whl");
    let wrong = run("pyrmathpressure-0.2.0-py3-none-manylinux_2_17_x86_64.whl");
    let _ = fs::remove_dir_all(&base);
    assert!(ok, "a wheel of the tag version passes");
    assert!(!wrong, "a wheel of another version fails");
}

#[test]
fn pyproject_names_the_repository_and_keeps_the_version() {
    let text = read("python/pyproject.toml");
    assert!(text.contains("[project.urls]\n"));
    assert!(text.contains("Homepage = \"https://ricemath.com\"\n"));
    assert!(text.contains("Repository = \"https://github.com/ricemath/ricemath-pressure\"\n"));
    assert!(text.contains("version = \"0.1.0\"\n"));
}
