//! CPAN archive metadata and workflow checks; absent repository folders skip in a crate archive.
use std::fs;
use std::path::Path;
use std::process::Command;

fn repo_text(folder: &str, file: &str) -> Option<String> {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    if !root.join(folder).is_dir() {
        eprintln!("skipping CPAN repository check: {folder} is absent");
        return None;
    }
    Some(fs::read_to_string(root.join(folder).join(file)).expect("required repository file"))
}

#[test]
fn cpan_archive_has_metadata_and_installation_files() {
    let Some(makefile) = repo_text("perl", "Makefile.PL") else {
        return;
    };
    for required in [
        "AUTHOR",
        "Kevin J. Rice <info@ricemath.com>",
        "META_MERGE",
        "apache_2_0",
        "FFI::CheckLib",
    ] {
        assert!(makefile.contains(required), "missing metadata: {required}");
    }
    for file in ["MANIFEST", "Changes", "LICENSE", "README.md"] {
        assert_ne!(repo_text("perl", file).expect("Perl directory"), "");
    }
}

#[test]
fn cpan_workflow_tests_archive_before_tag_only_publication() {
    let Some(workflow) = repo_text(".github", "workflows/cpan.yml") else {
        return;
    };
    for required in [
        "needs: test",
        "environment: cpan",
        "github.event_name == 'push'",
        "refs/tags/perl-v",
        "make distcheck",
        "make dist",
        "RICEMATH_PRESSURE_LIB",
        "archive_version",
        "exists=false",
        "HTTP $status",
    ] {
        assert!(
            workflow.contains(required),
            "missing workflow guard: {required}"
        );
    }
    assert!(!workflow.contains("Beams"));
    assert!(!workflow.contains("ricemath-beams"));
}

#[test]
fn cpan_versions_match_cargo_and_manifest_covers_package_files() {
    let Some(module) = repo_text("perl", "lib/Math/RiceMath/Pressure.pm") else {
        return;
    };
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let cargo = fs::read_to_string(root.join("Cargo.toml")).expect("Cargo manifest");
    let version = cargo
        .lines()
        .find_map(|line| line.strip_prefix("version = \""))
        .expect("Cargo version")
        .trim_end_matches('"');
    assert!(module.contains(&format!("our $VERSION = '{version}';")));
    let manifest = repo_text("perl", "MANIFEST").expect("Perl manifest");
    for name in [
        "Changes",
        "LICENSE",
        "README.md",
        "t/60-loader.t",
        "t/70-metadata.t",
        "lib/Math/RiceMath/Pressure/Functions.pm",
    ] {
        assert!(
            manifest.lines().any(|line| line == name),
            "unshipped: {name}"
        );
    }
}

#[test]
fn cpan_tag_version_script_rejects_mismatched_and_multiple_archives() {
    let Some(workflow) = repo_text(".github", "workflows/cpan.yml") else {
        return;
    };
    let step = workflow
        .split_once("name: Verify tag version")
        .expect("version step")
        .1;
    let run = step.split_once("run: |\n").expect("version script").1;
    let script = run
        .lines()
        .take_while(|line| line.starts_with("          "))
        .map(str::trim_start)
        .collect::<Vec<_>>()
        .join("\n");
    // The glob is replaced with positional arguments; the guard code runs unchanged.
    let script = script
        .replace(
            "archive=(dist/Math-RiceMath-Pressure-*.tar.gz)",
            "archive=(\"$@\")",
        )
        .replace("[ -f \"${archive[0]}\" ]", "[ -f \"$0\" ]");
    let run = |tag: &str, archives: &[&str]| {
        Command::new("bash")
            .args([
                "-eu",
                "-c",
                &script,
                concat!(env!("CARGO_MANIFEST_DIR"), "/Cargo.toml"),
            ])
            .args(archives)
            .env("GITHUB_REF_NAME", tag)
            .output()
            .expect("version script")
            .status
            .success()
    };
    for tag in ["v0.1.0", "perl-v0.1.0"] {
        assert!(run(tag, &["dist/Math-RiceMath-Pressure-0.1.0.tar.gz"]));
        assert!(run(tag, &["dist/Math-RiceMath-Pressure-v0.1.0.tar.gz"]));
    }
    assert!(!run(
        "v0.2.0",
        &["dist/Math-RiceMath-Pressure-0.1.0.tar.gz"]
    ));
    assert!(!run("v0.1.0", &[]));
    assert!(!run("v0.1.0", &["one.tar.gz", "two.tar.gz"]));
}
