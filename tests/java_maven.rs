//! Contracts for the Java archive, skipped in the unpacked Rust package.

use std::fs;
use std::path::Path;
use std::process::Command;

fn repository() -> Option<&'static Path> {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    if !root.join("java").is_dir() {
        eprintln!("skipped: Java folder is absent from the Rust package");
        return None;
    }
    Some(root)
}

#[test]
fn pom_has_library_coordinates_and_source_layout() {
    let Some(root) = repository() else { return };
    let pom = fs::read_to_string(root.join("java/pom.xml")).expect("Java POM");
    for text in [
        "<groupId>com.ricemath</groupId>",
        "<artifactId>ricemath-pressure</artifactId>",
        "<sourceDirectory>${project.basedir}</sourceDirectory>",
        "<include>src/**/*.java</include>",
        "<include>generated/**/*.java</include>",
        "maven-source-plugin",
        "maven-javadoc-plugin",
        "LICENSE-MIT",
        "LICENSE-APACHE",
    ] {
        assert!(pom.contains(text), "POM missing {text}");
    }
    assert!(!pom.contains("<dependencies>"));
}

#[test]
fn gate_rejects_a_different_pom_version() {
    let Some(root) = repository() else { return };
    let script = root.join("tools/check_java_version.sh");
    let pom = fs::read_to_string(root.join("java/pom.xml")).expect("Java POM");
    let version = env!("CARGO_PKG_VERSION");
    let temp = std::env::temp_dir().join(format!("java-pom-{}.xml", std::process::id()));
    fs::write(
        &temp,
        pom.replacen(
            &format!("<version>{version}</version>"),
            &format!("<version>{version}-mismatch</version>"),
            1,
        ),
    )
    .expect("temporary POM");
    let run = Command::new("sh")
        .arg(script)
        .arg(&temp)
        .current_dir(root)
        .output()
        .expect("version check");
    fs::remove_file(temp).expect("remove temporary POM");
    assert!(!run.status.success());
    assert!(String::from_utf8_lossy(&run.stderr).contains("POM/Cargo version mismatch"));
}

#[test]
fn maven_workflow_replays_before_tag_only_publish() {
    let Some(root) = repository() else { return };
    if !root.join(".github").is_dir() {
        eprintln!("skipped: workflow folder is absent");
        return;
    }
    let workflow = fs::read_to_string(root.join(".github/workflows/maven.yml")).expect("workflow");
    assert_eq!(workflow.matches("platform: ").count(), 5);
    for text in [
        "needs: [assemble, replay]",
        "if: github.event_name == 'push' && startsWith(github.ref, 'refs/tags/v')",
        "environment: maven-central",
        "-u RICEMATH_PRESSURE_LIB",
        "java/test/com/ricemath/pressure/ReplayTest.java",
        "ricemath-pressure-capi",
    ] {
        assert!(workflow.contains(text), "workflow missing {text}");
    }
    assert!(!workflow.contains("beams"));
}
