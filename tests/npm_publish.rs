//! Repository checks for the npm workflow; the crate archive has no workflow folder.
use std::{fs, path::Path};

fn workflow() -> Option<String> {
    let folder = Path::new(env!("CARGO_MANIFEST_DIR")).join(".github/workflows");
    if !folder.is_dir() {
        eprintln!("npm workflow check skipped: no .github/workflows in crate archive");
        return None;
    }
    Some(fs::read_to_string(folder.join("npm.yml")).expect("npm workflow must exist"))
}

#[test]
fn manual_runs_only_dry_run_and_only_push_tags_publish() {
    let Some(text) = workflow() else { return };
    let (build, publish) = text.split_once("\n  publish:\n").expect("publish job");
    assert!(build.contains("if: github.event_name == 'workflow_dispatch'"));
    assert!(build.contains("npm publish --dry-run --access public"));
    assert!(!build.contains("id-token: write"));
    assert!(publish.contains("needs: build"));
    assert!(publish.contains("if: github.event_name == 'push' && github.ref_type == 'tag' && startsWith(github.ref_name, 'npm-v')"));
    assert!(publish.contains("environment: npm"));
    assert!(publish.contains("id-token: write"));
    assert!(publish.contains("npm publish --provenance --access public"));
    assert_eq!(text.matches("id-token: write").count(), 1);
    assert!(!text.contains("secrets."));
    assert!(text.contains("tags: ['npm-v*']"));
    assert!(text.contains("if [ \"${REF_NAME}\" != \"npm-v${v}\" ]; then"));
    assert!(text.contains("node --test wasm/js/test/archive.test.mjs"));
    assert!(text.contains("node wasm/node/replay.mjs"));
}
