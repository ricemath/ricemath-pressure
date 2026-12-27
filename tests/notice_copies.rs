//! The NOTICE copies of the npm package and the C archive equal the root NOTICE, and the
//! packaging files name it. This is a test of the repository: it is not in the package.

use std::fs;

fn read(path: &str) -> String {
    fs::read_to_string(path).unwrap_or_else(|error| panic!("cannot read {path}: {error}"))
}

#[test]
fn npm_package_has_the_root_notice() {
    assert_eq!(read("NOTICE"), read("wasm/js/NOTICE"));
    assert!(read("wasm/js/package.json").contains("\"NOTICE\""));
}

#[test]
fn c_archive_stages_the_root_notice() {
    assert!(read(".github/workflows/c-release.yml").contains("LICENSE-APACHE NOTICE"));
}

#[test]
fn wheel_names_the_notice_as_a_licence_file() {
    assert!(read("python/pyproject.toml").contains("\"NOTICE\""));
    assert!(
        read(".github/workflows/platform-wheels.yml").contains("LICENSE-APACHE NOTICE python/")
    );
}

#[test]
fn notice_has_licence_texts_of_compiled_crates() {
    let notice = read("NOTICE");
    assert!(notice.contains("==== Licence texts of the code that compiled packages contain ===="));
    assert!(notice.contains("---- libm 0.2"));
}
