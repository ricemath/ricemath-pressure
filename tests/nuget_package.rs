//! `NuGet` packaging contracts; repository-only checks skip in the unpacked Rust crate.
use std::{fs, path::Path};

fn read(folder: &str, name: &str) -> Option<String> {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    if !root.join(folder).is_dir() {
        eprintln!("skipped: {folder} is absent from this package");
        return None;
    }
    Some(fs::read_to_string(root.join(folder).join(name)).expect("required packaging file"))
}

#[test]
fn package_contains_metadata_readme_xml_and_native_assets() {
    let Some(project) = read("csharp", "src/Ricemath.Pressure.csproj") else {
        return;
    };
    for required in [
        "<PackageId>RiceMath.Pressure</PackageId>",
        "<AssemblyName>Ricemath.Pressure</AssemblyName>",
        "<RootNamespace>Ricemath.Pressure</RootNamespace>",
        "<Authors>Kevin J. Rice</Authors>",
        "<PackageProjectUrl>https://ricemath.com</PackageProjectUrl>",
        "<PackageLicenseExpression>MIT OR Apache-2.0</PackageLicenseExpression>",
        "<RepositoryUrl>https://github.com/ricemath/ricemath-pressure</RepositoryUrl>",
        "<PackageReadmeFile>README.md</PackageReadmeFile>",
        "<GenerateDocumentationFile>true</GenerateDocumentationFile>",
        "$(NativeDir)",
        "runtimes/",
    ] {
        assert!(project.contains(required), "missing {required}");
    }
    assert!(!project.contains("PackageReference"));
}

#[test]
fn replay_uses_only_the_local_package_without_library_variables() {
    let Some(script) = read("csharp", "pack.sh") else {
        return;
    };
    for required in [
        "unset RICEMATH_PRESSURE_LIB LD_LIBRARY_PATH DYLD_LIBRARY_PATH",
        "dotnet pack csharp/src/Ricemath.Pressure.csproj",
        "<PackageReference Include=\"RiceMath.Pressure\"",
        "<clear />",
        "--configfile",
        "--no-restore",
        "csharp/examples/Example.cs",
        "Ricemath.Pressure.PackageTests.dll",
    ] {
        assert!(script.contains(required), "missing {required}");
    }
    assert!(!script.contains("ProjectReference"));
    assert!(!script.contains("dotnet nuget push"));
}

#[test]
fn workflow_builds_five_platforms_and_only_uploads_the_package() {
    let Some(workflow) = read(".github", "workflows/nuget.yml") else {
        return;
    };
    for rid in [
        "linux-x64",
        "linux-arm64",
        "osx-x64",
        "osx-arm64",
        "win-x64",
    ] {
        assert!(workflow.contains(&format!("rid: {rid}")), "missing {rid}");
    }
    for required in [
        "contents: read",
        "needs: build",
        "merge-multiple: true",
        "bash csharp/pack.sh target/csharp/native",
        "if: matrix.os == 'ubuntu-24.04'",
        "name: nuget-package",
        "target/csharp/pkg/*.nupkg",
    ] {
        assert!(workflow.contains(required), "missing {required}");
    }
    assert!(!workflow.contains("nuget push"));
    assert!(!workflow.contains("secrets."));
}

#[test]
fn pack_rejects_empty_and_incomplete_native_trees() {
    use std::process::Command;
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    if !root.join("csharp").is_dir() {
        eprintln!("skipped: csharp is absent from this package");
        return;
    }
    if !Command::new("bash")
        .args(["-c", "command -v dotnet >/dev/null"])
        .status()
        .is_ok_and(|status| status.success())
    {
        eprintln!("skipped: bash or dotnet is absent");
        return;
    }
    let temp = std::env::temp_dir().join(format!("pressure-nuget-{}", std::process::id()));
    fs::create_dir(&temp).expect("new temporary native tree");
    for expected in [
        "no native platforms supplied",
        "missing or empty native library",
    ] {
        let output = Command::new("bash")
            .arg(root.join("csharp/pack.sh"))
            .arg(&temp)
            .current_dir(root)
            .output()
            .expect("run pack.sh with invalid native tree");
        assert!(!output.status.success());
        assert!(
            String::from_utf8_lossy(&output.stderr).contains(expected),
            "expected {expected}: {}",
            String::from_utf8_lossy(&output.stderr)
        );
        fs::create_dir_all(temp.join("linux-x64/native")).expect("incomplete native tree");
    }
    fs::remove_dir_all(temp).expect("remove temporary native tree");
}
