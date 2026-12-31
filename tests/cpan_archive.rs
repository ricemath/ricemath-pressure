//! CPAN archive metadata and workflow checks; absent repository folders skip in a crate archive.
use std::fs;
use std::path::Path;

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
        assert!(!repo_text("perl", file).expect("Perl directory").is_empty());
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
