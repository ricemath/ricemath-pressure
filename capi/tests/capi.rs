//! Tests of the C calls: the cases of `spec/config_cases.tsv`, and each NULL pointer.

use core::ffi::{c_char, c_void};
use ricemath_pressure::settings::Settings;
use ricemath_pressure_capi::*;

fn unescape(s: &str) -> String {
    s.replace("\\n", "\n")
        .replace("\\r", "\r")
        .replace("\\t", "\t")
}

fn code_of(kind: &str) -> Option<i32> {
    Some(match kind {
        "UnknownKey" => RM_PRESSURE_CFG_UNKNOWN_KEY,
        "UnknownSet" => RM_PRESSURE_CFG_UNKNOWN_SET,
        "BadNumber" => RM_PRESSURE_CFG_BAD_NUMBER,
        "OutOfRange" => RM_PRESSURE_CFG_OUT_OF_RANGE,
        "NegativeStdDev" => RM_PRESSURE_CFG_NEGATIVE_STD_DEV,
        "BadSyntax" => RM_PRESSURE_CFG_BAD_SYNTAX,
        "TooDeep" => RM_PRESSURE_CFG_TOO_DEEP,
        "DuplicateKey" => RM_PRESSURE_CFG_DUPLICATE_KEY,
        "DuplicateSection" => RM_PRESSURE_CFG_DUPLICATE_SECTION,
        "NotSupported" => RM_PRESSURE_CFG_NOT_SUPPORTED,
        _ => return None,
    })
}

fn detail() -> rm_pressure_detail {
    rm_pressure_detail {
        kind: -1,
        argument: [0; 48],
        reason: [0; 64],
        line: 0,
        start: 0,
        end: 0,
    }
}

fn fresh() -> Settings {
    let mut s = Settings::DEFAULT;
    let mut d = detail();
    let p = (&raw mut s).cast::<c_void>();
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_default(p, size_of::<Settings>(), &raw mut d) },
        0
    );
    s
}

#[test]
fn config_cases_give_the_same_result_through_c() {
    let text = std::fs::read_to_string(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../`spec/config_cases.tsv`"
    ))
    .unwrap();
    let mut n = 0;
    for line in text
        .lines()
        .filter(|l| !l.starts_with('#') && !l.trim().is_empty())
    {
        let c: Vec<&str> = line.split('\t').collect();
        let (id, form, body, expect) = (c[0], c[1], unescape(c[2]), c[3]);
        let checks = c.get(4).copied().unwrap_or("");
        let mut s = fresh();
        let p = (&raw mut s).cast::<c_void>();
        let mut applied = 0usize;
        let mut d = detail();
        let status = if form == "yaml" {
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe {
                rm_pressure_settings_apply_yaml(
                    p,
                    body.as_ptr().cast::<c_char>(),
                    body.len(),
                    &raw mut applied,
                    &raw mut d,
                )
            }
        } else {
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe {
                rm_pressure_settings_apply_env_text(
                    p,
                    body.as_ptr().cast::<c_char>(),
                    body.len(),
                    &raw mut applied,
                    &raw mut d,
                )
            }
        };
        let words: Vec<&str> = expect.split(' ').collect();
        if words[0] == "ok" {
            assert_eq!(status, 0, "{id}");
            assert_eq!(applied.to_string(), words[1], "{id}");
        } else {
            assert_eq!(Some(status), code_of(words[1]), "{id}");
            assert_eq!(d.kind, status, "{id}");
            assert_eq!(d.line.to_string(), words[2], "{id}");
            assert_eq!(applied, 0, "{id}: output changed after an error");
        }
        for check in checks.split(';').filter(|c| !c.is_empty()) {
            let (key, rest) = check.split_once('=').unwrap();
            let (v, sd) = rest.split_once(' ').unwrap();
            let mut m = rm_pressure_measured {
                value: 0.0,
                std_dev: 0.0,
            };
            // SAFETY: pointers are null or refer to live values with the required lengths.
            let st = unsafe {
                rm_pressure_settings_get(p, key.as_ptr().cast(), key.len(), &raw mut m, &raw mut d)
            };
            assert_eq!(st, 0, "{id} {key}");
            assert_eq!(m.value, v.parse::<f64>().unwrap(), "{id} {key}");
            assert_eq!(m.std_dev, sd.parse::<f64>().unwrap(), "{id} {key} sd");
        }
        n += 1;
    }
    assert!(n >= 41);
}

#[test]
fn each_null_pointer_gives_its_status_group_0() {
    let mut s = fresh();
    let p = (&raw mut s).cast::<c_void>();
    let k = b"constants.speed_of_light";
    let kp = k.as_ptr().cast::<c_char>();
    let mut m = rm_pressure_measured {
        value: 0.0,
        std_dev: 0.0,
    };
    let nul = RM_PRESSURE_ERR_NULL_POINTER;
    let none = core::ptr::null_mut::<rm_pressure_detail>();

    let n = core::ptr::null_mut::<c_void>();
    let nc = core::ptr::null::<c_char>();
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_size(core::ptr::null_mut()) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_align(core::ptr::null_mut()) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_info_count(core::ptr::null_mut()) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_default(n, 1024, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_get(n, kp, k.len(), &raw mut m, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_get(p, nc, 0, &raw mut m, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_get(p, kp, k.len(), core::ptr::null_mut(), none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_set(n, kp, k.len(), 1.0, 0.0, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_set(p, nc, 0, 1.0, 0.0, none) },
        nul
    );
}

#[test]
fn each_null_pointer_gives_its_status_group_1() {
    let mut s = fresh();
    let p = (&raw mut s).cast::<c_void>();
    let k = b"constants.speed_of_light";
    let kp = k.as_ptr().cast::<c_char>();
    let mut usz = 0usize;
    let nul = RM_PRESSURE_ERR_NULL_POINTER;
    let none = core::ptr::null_mut::<rm_pressure_detail>();

    let n = core::ptr::null_mut::<c_void>();
    let nc = core::ptr::null::<c_char>();
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_set_fraction(n, kp, k.len(), 1, 2, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_set_fraction(p, nc, 0, 1, 2, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_set_named(n, kp, k.len(), kp, 1, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_set_named(p, nc, 0, kp, 1, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_set_named(p, kp, k.len(), nc, 0, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_apply_yaml(n, kp, 1, &raw mut usz, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_apply_yaml(p, nc, 0, &raw mut usz, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_apply_yaml(p, kp, 0, core::ptr::null_mut(), none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_apply_env_text(n, kp, 1, &raw mut usz, none) },
        nul
    );
}

#[test]
fn each_null_pointer_gives_its_status_group_2() {
    let mut s = fresh();
    let p = (&raw mut s).cast::<c_void>();
    let k = b"constants.speed_of_light";
    let kp = k.as_ptr().cast::<c_char>();
    let mut m = rm_pressure_measured {
        value: 0.0,
        std_dev: 0.0,
    };
    let mut usz = 0usize;
    let mut u = 0u64;
    let mut fl = 0i32;
    let mut buf = [c_char::default(); 16];
    let nul = RM_PRESSURE_ERR_NULL_POINTER;
    let none = core::ptr::null_mut::<rm_pressure_detail>();

    let n = core::ptr::null_mut::<c_void>();
    let nc = core::ptr::null::<c_char>();
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_apply_env_text(p, nc, 0, &raw mut usz, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_apply_env_text(p, kp, 0, core::ptr::null_mut(), none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_apply_env_var(n, kp, 1, kp, 1, &raw mut fl, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_apply_env_var(p, nc, 0, kp, 1, &raw mut fl, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_apply_env_var(p, kp, 1, nc, 0, &raw mut fl, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_apply_env_var(p, kp, 1, kp, 1, core::ptr::null_mut(), none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_yaml(n, buf.as_mut_ptr(), 16, &raw mut usz, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_yaml(p, core::ptr::null_mut(), 16, &raw mut usz, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_yaml(p, buf.as_mut_ptr(), 16, core::ptr::null_mut(), none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_fingerprint(n, &raw mut u, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_fingerprint(p, core::ptr::null_mut(), none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_validate(n, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_info(0, 0, core::ptr::null_mut(), 16, &raw mut usz, none) },
        nul
    );
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe {
            rm_pressure_settings_info(0, 0, buf.as_mut_ptr(), 16, core::ptr::null_mut(), none)
        },
        nul
    );
    // The detail names the argument.
    let mut d = detail();
    assert_eq!(
        // SAFETY: pointers are null or refer to live values with the required lengths.
        unsafe { rm_pressure_settings_get(n, kp, k.len(), &raw mut m, &raw mut d) },
        nul
    );
    assert_eq!(d.kind, nul);
    assert_eq!(&d.argument[..8], b"settings");
}
#[test]
fn buffer_protocol_and_errors_keep_outputs() {
    let s = fresh();
    let p = (&raw const s).cast::<c_void>();
    let mut needed = 0usize;
    let mut buf = [c_char::from(7_i8); 4];

    let st =

            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe { rm_pressure_settings_yaml(p, buf.as_mut_ptr(), 4, &raw mut needed, core::ptr::null_mut()) };
    assert_eq!(st, RM_PRESSURE_ERR_BUFFER_TOO_SMALL);
    assert_eq!(buf, [7; 4]);
    assert_eq!(needed, s.yaml().to_string().len() + 1);
    let st =
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe { rm_pressure_settings_info(
            99,
            0,
            buf.as_mut_ptr(),
            4,
            &raw mut needed,
            core::ptr::null_mut(),
        ) };
    assert_eq!(st, RM_PRESSURE_ERR_OUT_OF_RANGE);
    let st =
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe { rm_pressure_settings_info(
            0,
            99,
            buf.as_mut_ptr(),
            4,
            &raw mut needed,
            core::ptr::null_mut(),
        ) };
    assert_eq!(st, RM_PRESSURE_ERR_OUT_OF_RANGE);
    let bad = [0xffu8, 0xfe];
    let mut m = rm_pressure_measured {
        value: 5.0,
        std_dev: 6.0,
    };
    let st =
            // SAFETY: pointers are null or refer to live values with the required lengths.
            unsafe { rm_pressure_settings_get(p, bad.as_ptr().cast(), 2, &raw mut m, core::ptr::null_mut()) };
    assert_eq!(st, RM_PRESSURE_CFG_BAD_SYNTAX);
    assert_eq!((m.value, m.std_dev), (5.0, 6.0));
}
