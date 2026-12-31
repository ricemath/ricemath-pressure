//! Linux: the shared library names itself (SONAME), so a program linked with its full path
//! keeps only the short name. Needs `cargo build -p ricemath-pressure-capi` first.
#![cfg(target_os = "linux")]

use std::io::Write;
use std::path::PathBuf;
use std::process::Command;

const SHORT_NAME: &str = "libricemath_pressure_capi.so";

/// The shared library, or `None` when it is absent on a musl or cross-built target,
/// where Rust may not make one with its usual settings.
fn library_path() -> Result<Option<PathBuf>, String> {
    let root = match std::env::var("CARGO_TARGET_DIR") {
        Ok(dir) => PathBuf::from(dir),
        Err(_) => PathBuf::from(env!("CARGO_MANIFEST_DIR"))
            .join("..")
            .join("target"),
    };
    let triple = env!("RM_CAPI_BUILD_TARGET");
    let mut tried = Vec::new();
    for profile in ["debug", "release"] {
        for folder in [root.join(profile), root.join(triple).join(profile)] {
            let path = folder.join(SHORT_NAME);
            if path.is_file() {
                return Ok(Some(path));
            }
            tried.push(path.display().to_string());
        }
    }
    let cross = env!("RM_CAPI_BUILD_HOST") != triple;
    if cfg!(target_env = "musl") || cross {
        // Written through io::Write so the test output stays one line without a print macro.
        let _ = writeln!(
            std::io::stderr(),
            "soname: no shared library for target {triple} (musl or cross build), test skipped"
        );
        return Ok(None);
    }
    Err(format!(
        "{SHORT_NAME} is missing; looked in: {}; run cargo build -p ricemath-pressure-capi",
        tried.join(", ")
    ))
}

fn run(program: &str, args: &[&str]) -> Result<String, String> {
    let output = Command::new(program)
        .args(args)
        .output()
        .map_err(|error| format!("{program}: {error}"))?;
    if !output.status.success() {
        return Err(format!(
            "{program} failed: {}",
            String::from_utf8_lossy(&output.stderr)
        ));
    }
    Ok(String::from_utf8_lossy(&output.stdout).into_owned())
}

#[test]
fn soname_is_the_short_name() -> Result<(), String> {
    let Some(library) = library_path()? else {
        return Ok(());
    };
    let text = run("readelf", &["-d", &library.to_string_lossy()])?;
    let expected = format!("Library soname: [{SHORT_NAME}]");
    if text.contains(&expected) {
        Ok(())
    } else {
        Err(format!("no `{expected}` in readelf -d output:\n{text}"))
    }
}

#[test]
fn program_linked_with_full_path_needs_only_the_short_name() -> Result<(), String> {
    let Some(library) = library_path()? else {
        return Ok(());
    };
    let dir = std::env::temp_dir().join(format!("ricemath-soname-{}", std::process::id()));
    std::fs::create_dir_all(&dir).map_err(|error| error.to_string())?;
    let source = dir.join("prog.c");
    let program = dir.join("prog");
    std::fs::write(
        &source,
        "#include <stddef.h>\n\
         #include <stdint.h>\n\
         int32_t rm_pressure_settings_size(size_t *out);\n\
         int main(void) { size_t size = 0; return rm_pressure_settings_size(&size) == 0 ? 0 : 1; }\n",
    )
    .map_err(|error| error.to_string())?;
    run(
        "cc",
        &[
            "-o",
            &program.to_string_lossy(),
            &source.to_string_lossy(),
            "-Wl,--no-as-needed",
            &library.to_string_lossy(),
            "-lm",
            "-ldl",
            "-lpthread",
        ],
    )?;
    let text = run("readelf", &["-d", &program.to_string_lossy()])?;
    let needed: Vec<&str> = text
        .lines()
        .filter(|line| line.contains("(NEEDED)"))
        .collect();
    let _ = std::fs::remove_dir_all(&dir);
    let names_library = needed
        .iter()
        .any(|line| line.contains(&format!("[{SHORT_NAME}]")));
    let has_path = needed.iter().any(|line| line.contains('/'));
    if names_library && !has_path {
        Ok(())
    } else {
        Err(format!(
            "NEEDED entries are not the short name only:\n{}",
            needed.join("\n")
        ))
    }
}
