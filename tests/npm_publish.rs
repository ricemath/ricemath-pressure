//! Repository checks for the npm workflow; the crate archive has no workflow folder.
use std::{fs, path::Path};

fn workflow() -> Option<String> {
    let folder = Path::new(env!("CARGO_MANIFEST_DIR")).join(".github");
    if !folder.is_dir() {
        eprintln!("npm workflow check skipped: no .github in crate archive");
        return None;
    }
    Some(fs::read_to_string(folder.join("workflows/npm.yml")).expect("npm workflow must exist"))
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

#[test]
fn version_check_accepts_matching_tag_and_rejects_other_versions() {
    let Some(text) = workflow() else { return };
    let version_step = text
        .split("name: tag is npm-v plus the version")
        .nth(1)
        .expect("version step");
    let block = version_step
        .split_once("        run: |\n")
        .expect("run script")
        .1;
    let mut script = String::new();
    for line in block
        .lines()
        .take_while(|line| line.starts_with("          "))
    {
        script.push_str(line.trim_start());
        script.push('\n');
    }
    assert!(script.contains("exit 1"));
    for (reference, expected) in [
        (format!("npm-v{}", env!("CARGO_PKG_VERSION")), true),
        ("npm-v-wrong-version".to_string(), false),
        (env!("CARGO_PKG_VERSION").to_string(), false),
    ] {
        let output = std::process::Command::new("sh")
            .args(["-eu", "-c", &script])
            .env("REF_NAME", &reference)
            .current_dir(env!("CARGO_MANIFEST_DIR"))
            .output()
            .expect("run version guard");
        assert_eq!(output.status.success(), expected, "{reference}");
    }
}
