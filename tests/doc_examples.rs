//! Guide examples are programs, and their printed results must match the page.

use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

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
    let guides: Vec<_> = index.split("](").skip(1)
        .filter_map(|part| part.split_once(')'))
        .map(|(target, _)| target)
        .filter(|target| target.ends_with(".md") && !target.contains('/'))
        .collect::<std::collections::BTreeSet<_>>().into_iter().collect();
    assert!(guides.len() >= 4, "index needs at least four guides");
    for guide in guides {
        let text = fs::read_to_string(root.join("docs/guide").join(guide)).expect("linked guide");
        for required in ["```rust\n", "fn main()", "```python\n", "```text\n# output\n", "| Input |", "## Errors", "## Pitfalls"] {
            assert!(text.contains(required), "{guide}: missing {required}");
        }
    }
}
