//! C library of `ricemath-pressure`: error codes and the settings record.
//!
//! Each export is `rm_pressure_<name>` and returns an `int32_t` status (0 is success). The
//! header `capi/include/ricemath_pressure.h` is written from this file by `tools/gen_capi.py`.
//! The exports call the functions of the modules `settings` and `config`; they have no parser of
//! their own. They allocate no memory, keep no thread-local state and let no panic cross the
//! boundary. After an error the outputs are unchanged (the one exception is `needed`, which the
//! size protocol of the text exports always sets).
//!
//! `unsafe` code is only at the C boundary, each time with a `// SAFETY:` comment.

// `Fail` is large on purpose: boxing it would allocate memory, and the exports allocate none.
#![expect(clippy::result_large_err, reason = "numeric and C-boundary code: the rule does not fit here")]

use core::ffi::{c_char, c_void};
use core::fmt::{self, Display, Write};
use core::panic::AssertUnwindSafe;
use ricemath_pressure::Error;
use ricemath_pressure::config::{ConfigError, ConfigErrorKind};
use ricemath_pressure::settings::Settings;
use ricemath_pressure::uncertain::{Measured, UncertainError, WarningKind};
use std::panic::catch_unwind;

pub mod calls;
pub mod calls_batch;
pub mod calls_other;
pub mod calls_u;

/// Success.
pub const RM_PRESSURE_OK: i32 = 0;
/// `Error::OutOfRange`.
pub const RM_PRESSURE_ERR_OUT_OF_RANGE: i32 = 1;
/// `Error::NotFinite`.
pub const RM_PRESSURE_ERR_NOT_FINITE: i32 = 2;
/// `Error::BadSetting`.
pub const RM_PRESSURE_ERR_BAD_SETTING: i32 = 3;
/// `UncertainError::BadStdDev`.
pub const RM_PRESSURE_ERR_BAD_STD_DEV: i32 = 10;
/// `UncertainError::BadCorrelation`.
pub const RM_PRESSURE_ERR_BAD_CORRELATION: i32 = 11;
/// `UncertainError::Unavailable`.
pub const RM_PRESSURE_ERR_UNAVAILABLE: i32 = 12;
/// A batch slice has not the length of the result (cannot happen with one length `n`).
pub const RM_PRESSURE_ERR_LENGTH_MISMATCH: i32 = 13;
/// `ConfigErrorKind::UnknownKey`.
pub const RM_PRESSURE_CFG_UNKNOWN_KEY: i32 = 20;
/// `ConfigErrorKind::UnknownSet`.
pub const RM_PRESSURE_CFG_UNKNOWN_SET: i32 = 21;
/// `ConfigErrorKind::BadNumber`.
pub const RM_PRESSURE_CFG_BAD_NUMBER: i32 = 22;
/// `ConfigErrorKind::OutOfRange`.
pub const RM_PRESSURE_CFG_OUT_OF_RANGE: i32 = 23;
/// `ConfigErrorKind::NegativeStdDev`.
pub const RM_PRESSURE_CFG_NEGATIVE_STD_DEV: i32 = 24;
/// `ConfigErrorKind::BadSyntax` (also a text that is not UTF-8).
pub const RM_PRESSURE_CFG_BAD_SYNTAX: i32 = 25;
/// `ConfigErrorKind::TooDeep`.
pub const RM_PRESSURE_CFG_TOO_DEEP: i32 = 26;
/// `ConfigErrorKind::DuplicateKey`.
pub const RM_PRESSURE_CFG_DUPLICATE_KEY: i32 = 27;
/// `ConfigErrorKind::DuplicateSection`.
pub const RM_PRESSURE_CFG_DUPLICATE_SECTION: i32 = 28;
/// `ConfigErrorKind::NotSupported`.
pub const RM_PRESSURE_CFG_NOT_SUPPORTED: i32 = 29;
/// A required pointer is NULL.
pub const RM_PRESSURE_ERR_NULL_POINTER: i32 = 100;
/// An internal error (a panic, or a settings block that is not aligned).
pub const RM_PRESSURE_ERR_INTERNAL: i32 = 101;
/// The caller buffer is too small; `needed` holds the size.
pub const RM_PRESSURE_ERR_BUFFER_TOO_SMALL: i32 = 102;

/// Info field: the key.
pub const RM_PRESSURE_INFO_KEY: i32 = 0;
/// Info field: the unit.
pub const RM_PRESSURE_INFO_UNIT: i32 = 1;
/// Info field: the citation.
pub const RM_PRESSURE_INFO_CITATION: i32 = 2;
/// Info field: the locator.
pub const RM_PRESSURE_INFO_LOCATOR: i32 = 3;
/// Info field: the text.
pub const RM_PRESSURE_INFO_TEXT: i32 = 4;

/// Warning kind: no warning.
pub const RM_PRESSURE_WARN_NONE: i32 = 0;
/// Warning kind: the value is near a limit.
pub const RM_PRESSURE_WARN_NEAR_LIMIT: i32 = 1;
/// Warning kind: an input is outside the calibration.
pub const RM_PRESSURE_WARN_OUTSIDE_CALIBRATION: i32 = 2;

/// Details of an error: the status again, the argument name, the reason, and the place in a config text.
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_detail {
    /// The status (the same as the return value).
    pub kind: i32,
    /// The name of the argument (NUL-terminated, cut when too long).
    pub argument: [u8; 48],
    /// The reason in words (NUL-terminated, cut when too long).
    pub reason: [u8; 64],
    /// The line of a config error (0 when none).
    pub line: u32,
    /// The first byte of the wrong text.
    pub start: u32,
    /// The byte after the last byte of the wrong text.
    pub end: u32,
}

/// A measured number.
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_measured {
    /// The value.
    pub value: f64,
    /// The standard deviation.
    pub std_dev: f64,
}

/// An uncertain result.
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_uncertain {
    /// The value.
    pub value: f64,
    /// The standard deviation.
    pub std_dev: f64,
    /// The warning kind (`RM_PRESSURE_WARN_*`).
    pub warning_kind: i32,
    /// The name of the input of the warning (NUL-terminated).
    pub warning_input: [u8; 48],
}

/// The budget of an estimate.
#[repr(C)]
#[derive(Clone, Copy)]
#[expect(non_camel_case_types, reason = "numeric and C-boundary code: the rule does not fit here")]
pub struct rm_pressure_budget {
    /// The value.
    pub value: f64,
    /// The part from the inputs of the caller.
    pub from_inputs: f64,
    /// The part from the settings.
    pub from_settings: f64,
    /// The intrinsic scatter.
    pub scatter: f64,
    /// The total.
    pub total: f64,
    /// The warning kind (`RM_PRESSURE_WARN_*`).
    pub warning_kind: i32,
    /// The name of the input of the warning (NUL-terminated).
    pub warning_input: [u8; 48],
}

/// A writer into a fixed slice that counts all bytes and keeps what fits.
struct Slice<'a> {
    buf: &'a mut [u8],
    len: usize,
}

impl Write for Slice<'_> {
    fn write_str(&mut self, s: &str) -> fmt::Result {
        let room = self.buf.len().saturating_sub(self.len);
        let n = room.min(s.len());
        if n > 0 {
            self.buf[self.len..self.len + n].copy_from_slice(&s.as_bytes()[..n]);
        }
        self.len += s.len();
        Ok(())
    }
}

/// Writes `value` into a NUL-terminated field, cut when too long.
fn put_text(field: &mut [u8], value: &dyn Display) {
    let room = field.len() - 1;
    let mut w = Slice {
        buf: &mut field[..room],
        len: 0,
    };
    let _ = write!(w, "{value}");
    let end = w.len.min(room);
    field[end] = 0;
}

/// An error with its details.
struct Fail {
    code: i32,
    detail: rm_pressure_detail,
}

fn fail(code: i32, argument: &str, reason: &dyn Display, at: (u32, u32, u32)) -> Fail {
    let mut detail = rm_pressure_detail {
        kind: code,
        argument: [0; 48],
        reason: [0; 64],
        line: at.0,
        start: at.1,
        end: at.2,
    };
    put_text(&mut detail.argument, &argument);
    put_text(&mut detail.reason, reason);
    Fail { code, detail }
}

fn from_error(e: &Error) -> Fail {
    let (code, argument) = match *e {
        Error::OutOfRange { argument } => (RM_PRESSURE_ERR_OUT_OF_RANGE, argument),
        Error::NotFinite { argument } => (RM_PRESSURE_ERR_NOT_FINITE, argument),
        Error::BadSetting { setting } => (RM_PRESSURE_ERR_BAD_SETTING, setting),
        _ => (RM_PRESSURE_ERR_INTERNAL, ""),
    };
    fail(code, argument, e, (0, 0, 0))
}

#[expect(dead_code, reason = "numeric and C-boundary code: the rule does not fit here")]
fn from_uncertain(e: &UncertainError) -> Fail {
    match e {
        UncertainError::BadStdDev { input } => {
            fail(RM_PRESSURE_ERR_BAD_STD_DEV, input, e, (0, 0, 0))
        }
        UncertainError::BadCorrelation { .. } => {
            fail(RM_PRESSURE_ERR_BAD_CORRELATION, "", e, (0, 0, 0))
        }
        UncertainError::Unavailable(_) => fail(RM_PRESSURE_ERR_UNAVAILABLE, "", e, (0, 0, 0)),
        UncertainError::Plain(p) => from_error(p),
        _ => fail(RM_PRESSURE_ERR_INTERNAL, "", e, (0, 0, 0)),
    }
}

fn from_config(e: &ConfigError) -> Fail {
    let code = match e.kind {
        ConfigErrorKind::UnknownKey => RM_PRESSURE_CFG_UNKNOWN_KEY,
        ConfigErrorKind::UnknownSet => RM_PRESSURE_CFG_UNKNOWN_SET,
        ConfigErrorKind::BadNumber => RM_PRESSURE_CFG_BAD_NUMBER,
        ConfigErrorKind::OutOfRange => RM_PRESSURE_CFG_OUT_OF_RANGE,
        ConfigErrorKind::NegativeStdDev => RM_PRESSURE_CFG_NEGATIVE_STD_DEV,
        ConfigErrorKind::BadSyntax => RM_PRESSURE_CFG_BAD_SYNTAX,
        ConfigErrorKind::TooDeep => RM_PRESSURE_CFG_TOO_DEEP,
        ConfigErrorKind::DuplicateKey => RM_PRESSURE_CFG_DUPLICATE_KEY,
        ConfigErrorKind::DuplicateSection => RM_PRESSURE_CFG_DUPLICATE_SECTION,
        ConfigErrorKind::NotSupported => RM_PRESSURE_CFG_NOT_SUPPORTED,
        _ => RM_PRESSURE_ERR_INTERNAL,
    };
    fail(code, "", &e.kind, (e.line, e.start, e.end))
}

fn null(argument: &str) -> Fail {
    fail(
        RM_PRESSURE_ERR_NULL_POINTER,
        argument,
        &"pointer is NULL",
        (0, 0, 0),
    )
}

/// Runs `f`, stops a panic, and writes the details. Returns the status.
unsafe fn run(detail: *mut rm_pressure_detail, f: impl FnOnce() -> Result<(), Fail>) -> i32 {
    let result = catch_unwind(AssertUnwindSafe(f)).unwrap_or_else(|_| {
        Err(fail(
            RM_PRESSURE_ERR_INTERNAL,
            "",
            &"internal error",
            (0, 0, 0),
        ))
    });
    let (code, d) = match result {
        Ok(()) => (RM_PRESSURE_OK, None),
        Err(fl) => (fl.code, Some(fl.detail)),
    };
    if !detail.is_null() {
        let value = d.unwrap_or_else(|| fail(RM_PRESSURE_OK, "", &"", (0, 0, 0)).detail);
        // SAFETY: the caller promises that a non-NULL `detail` points to a writable struct.
        unsafe { detail.write(value) };
    }
    code
}

/// Reads text from a pointer and a length. The text is bytes of UTF-8, not NUL-terminated.
unsafe fn text<'a>(ptr: *const c_char, len: usize, name: &str) -> Result<&'a str, Fail> {
    if ptr.is_null() {
        return Err(null(name));
    }
    // SAFETY: the caller promises that `ptr` points to `len` readable bytes.
    let bytes = unsafe { core::slice::from_raw_parts(ptr.cast::<u8>(), len) };
    core::str::from_utf8(bytes).map_err(|_| {
        fail(
            RM_PRESSURE_CFG_BAD_SYNTAX,
            name,
            &"text is not UTF-8",
            (0, 0, 0),
        )
    })
}

/// A checked pointer to a settings block.
fn block(ptr: *const c_void) -> Result<*mut Settings, Fail> {
    if ptr.is_null() {
        return Err(null("settings"));
    }
    if (ptr as usize) % align_of::<Settings>() != 0 {
        return Err(fail(
            RM_PRESSURE_ERR_INTERNAL,
            "settings",
            &"block is not aligned",
            (0, 0, 0),
        ));
    }
    Ok(ptr.cast::<Settings>().cast_mut())
}

/// A checked output pointer.
fn out<T>(ptr: *mut T, name: &str) -> Result<*mut T, Fail> {
    if ptr.is_null() {
        Err(null(name))
    } else {
        Ok(ptr)
    }
}

/// Gives a text to a caller buffer. Writes nothing when it does not fit; `needed` is always set.
unsafe fn give(
    value: &dyn Display,
    buf: *mut c_char,
    cap: usize,
    needed: *mut usize,
) -> Result<(), Fail> {
    let needed = out(needed, "needed")?;
    if buf.is_null() && cap > 0 {
        return Err(null("buf"));
    }
    let mut count = Slice {
        buf: &mut [],
        len: 0,
    };
    let _ = write!(count, "{value}");
    let total = count.len + 1;
    // SAFETY: `needed` is not NULL and the caller promises it is writable.
    unsafe { needed.write(total) };
    if cap < total {
        return Err(fail(
            RM_PRESSURE_ERR_BUFFER_TOO_SMALL,
            "buf",
            &"buffer is too small",
            (0, 0, 0),
        ));
    }
    // SAFETY: `buf` is not NULL here (`cap >= total >= 1`) and the caller promises `cap` writable bytes.
    let dst = unsafe { core::slice::from_raw_parts_mut(buf.cast::<u8>(), total) };
    let (body, nul) = dst.split_at_mut(total - 1);
    let mut w = Slice { buf: body, len: 0 };
    let _ = write!(w, "{value}");
    nul[0] = 0;
    Ok(())
}

/// The size in bytes of the settings block that the caller gives.
///
/// # Safety
/// `out` must be NULL or point to a writable `size_t`.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_settings_size(out: *mut usize) -> i32 {
    // SAFETY: `run` accepts a NULL detail; the closure writes only to a checked pointer.
    unsafe {
        run(core::ptr::null_mut(), || {
            // SAFETY: the pointer is checked and the caller promises it is writable.
            out_write(out, size_of::<Settings>())
        })
    }
}

/// The alignment in bytes of the settings block.
///
/// # Safety
/// `out` must be NULL or point to a writable `size_t`.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_settings_align(out: *mut usize) -> i32 {
    // SAFETY: `run` accepts a NULL detail; the closure writes only to a checked pointer.
    unsafe {
        run(core::ptr::null_mut(), || {
            out_write(out, align_of::<Settings>())
        })
    }
}

fn out_write<T>(ptr: *mut T, value: T) -> Result<(), Fail> {
    let ptr = out(ptr, "out")?;
    // SAFETY: the pointer is not NULL; the caller promises it is writable.
    unsafe { ptr.write(value) };
    Ok(())
}

/// Writes the default settings (`Settings::DEFAULT`) into the block.
///
/// # Safety
/// `settings` must be NULL or point to `size` writable bytes with the alignment of `rm_pressure_settings_align`.
/// `detail` must be NULL or point to a writable struct.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_settings_default(
    settings: *mut c_void,
    size: usize,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let p = block(settings)?;
            if size < size_of::<Settings>() {
                return Err(fail(
                    RM_PRESSURE_ERR_OUT_OF_RANGE,
                    "size",
                    &"block is too small",
                    (0, 0, 0),
                ));
            }
            // SAFETY: `p` is not NULL, aligned, and the block has at least `size_of::<Settings>()` bytes.
            p.write(Settings::DEFAULT);
            Ok(())
        })
    }
}

/// Reads a number by key.
///
/// # Safety
/// The pointers must be NULL or valid for their use; `key` has `key_len` bytes.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_settings_get(
    settings: *const c_void,
    key: *const c_char,
    key_len: usize,
    result: *mut rm_pressure_measured,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let s = &*block(settings)?;
            let key = text(key, key_len, "key")?;
            let result = out(result, "result")?;
            let m = s.get(key).ok_or_else(|| {
                from_config(&ConfigError {
                    kind: ConfigErrorKind::UnknownKey,
                    line: 0,
                    start: 0,
                    end: 0,
                })
            })?;
            result.write(rm_pressure_measured {
                value: m.value(),
                std_dev: m.std_dev(),
            });
            Ok(())
        })
    }
}

/// Sets a number and its standard deviation by key. For a key `name_sd` the `value` is the standard deviation.
///
/// # Safety
/// The pointers must be NULL or valid for their use; `key` has `key_len` bytes.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_settings_set(
    settings: *mut c_void,
    key: *const c_char,
    key_len: usize,
    value: f64,
    std_dev: f64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let s = &mut *block(settings)?;
            let key = text(key, key_len, "key")?;
            let m = Measured::new(value, std_dev).map_err(|e| from_uncertain(&e))?;
            s.set(key, m).map_err(|e| from_config(&e))
        })
    }
}

/// Sets a number by key to the fraction `num/den` (standard deviation 0).
///
/// # Safety
/// The pointers must be NULL or valid for their use; `key` has `key_len` bytes.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_settings_set_fraction(
    settings: *mut c_void,
    key: *const c_char,
    key_len: usize,
    num: i64,
    den: i64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let s = &mut *block(settings)?;
            let key = text(key, key_len, "key")?;
            s.set_fraction(key, num, den).map_err(|e| from_config(&e))
        })
    }
}

/// Selects a named set for a set field.
///
/// # Safety
/// The pointers must be NULL or valid for their use; each text has its length in bytes.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_settings_set_named(
    settings: *mut c_void,
    key: *const c_char,
    key_len: usize,
    set_key: *const c_char,
    set_key_len: usize,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let s = &mut *block(settings)?;
            let key = text(key, key_len, "key")?;
            let set_key = text(set_key, set_key_len, "set_key")?;
            s.set_named(key, set_key).map_err(|e| from_config(&e))
        })
    }
}

/// Applies the text of a `.yml` file. `applied` gets the number of lines applied.
///
/// # Safety
/// The pointers must be NULL or valid for their use; `text` has `text_len` bytes.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_settings_apply_yaml(
    settings: *mut c_void,
    text: *const c_char,
    text_len: usize,
    applied: *mut usize,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let s = &mut *block(settings)?;
            let t = self::text(text, text_len, "text")?;
            let applied = out(applied, "applied")?;
            applied.write(s.apply_yaml(t).map_err(|e| from_config(&e))?);
            Ok(())
        })
    }
}

/// Applies the text of a `.env` file. `applied` gets the number of lines applied.
///
/// # Safety
/// The pointers must be NULL or valid for their use; `text` has `text_len` bytes.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_settings_apply_env_text(
    settings: *mut c_void,
    text: *const c_char,
    text_len: usize,
    applied: *mut usize,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let s = &mut *block(settings)?;
            let t = self::text(text, text_len, "text")?;
            let applied = out(applied, "applied")?;
            applied.write(s.apply_env_text(t).map_err(|e| from_config(&e))?);
            Ok(())
        })
    }
}

/// Applies one environment variable. `applied` gets 1, or 0 when the name is not for this library.
///
/// # Safety
/// The pointers must be NULL or valid for their use; each text has its length in bytes.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_settings_apply_env_var(
    settings: *mut c_void,
    name: *const c_char,
    name_len: usize,
    value: *const c_char,
    value_len: usize,
    applied: *mut i32,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let s = &mut *block(settings)?;
            let name = text(name, name_len, "name")?;
            let value = text(value, value_len, "value")?;
            let applied = out(applied, "applied")?;
            applied.write(i32::from(
                s.apply_env_var(name, value).map_err(|e| from_config(&e))?,
            ));
            Ok(())
        })
    }
}

/// Writes the settings as config text (NUL-terminated) into the caller buffer. `needed` gets the
/// size with the NUL byte. `buf` may be NULL when `cap` is 0, to ask for the size.
///
/// # Safety
/// The pointers must be NULL or valid for their use; `buf` has `cap` writable bytes.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_settings_yaml(
    settings: *const c_void,
    buf: *mut c_char,
    cap: usize,
    needed: *mut usize,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let s = &*block(settings)?;
            give(&s.yaml(), buf, cap, needed)
        })
    }
}

/// The fingerprint (FNV-1a, 64 bit, of the config text) of the settings.
///
/// # Safety
/// The pointers must be NULL or valid for their use.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_settings_fingerprint(
    settings: *const c_void,
    result: *mut u64,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let s = &*block(settings)?;
            out_write(result, s.fingerprint())
        })
    }
}

/// Checks that each value is finite and in its range.
///
/// # Safety
/// The pointers must be NULL or valid for their use.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_settings_validate(
    settings: *const c_void,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let s = &*block(settings)?;
            s.validate().map_err(|e| from_config(&e))
        })
    }
}

/// The number of entries for `rm_pressure_settings_info`.
///
/// # Safety
/// `out` must be NULL or point to a writable `size_t`.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_settings_info_count(out: *mut usize) -> i32 {
    // SAFETY: `run` accepts a NULL detail; the closure writes only to a checked pointer.
    unsafe {
        run(core::ptr::null_mut(), || {
            out_write(out, Settings::info().len())
        })
    }
}

/// Gives one field (`RM_PRESSURE_INFO_*`) of one entry of the table of settings as text, like `rm_pressure_settings_yaml`.
///
/// # Safety
/// The pointers must be NULL or valid for their use; `buf` has `cap` writable bytes.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_pressure_settings_info(
    index: usize,
    field: i32,
    buf: *mut c_char,
    cap: usize,
    needed: *mut usize,
    detail: *mut rm_pressure_detail,
) -> i32 {
    // SAFETY: the caller keeps the promises of this function.
    unsafe {
        run(detail, || {
            let range = |argument| {
                fail(
                    RM_PRESSURE_ERR_OUT_OF_RANGE,
                    argument,
                    &"outside its range",
                    (0, 0, 0),
                )
            };
            let i = Settings::info().get(index).ok_or_else(|| range("index"))?;
            let value = match field {
                RM_PRESSURE_INFO_KEY => i.key,
                RM_PRESSURE_INFO_UNIT => i.unit,
                RM_PRESSURE_INFO_CITATION => i.citation,
                RM_PRESSURE_INFO_LOCATOR => i.locator,
                RM_PRESSURE_INFO_TEXT => i.text,
                _ => return Err(range("field")),
            };
            give(&value, buf, cap, needed)
        })
    }
}

/// Makes an uncertain result for the C structs (used by later calls).
#[must_use]
pub fn uncertain_parts(
    value: f64,
    std_dev: f64,
    warning: Option<ricemath_pressure::uncertain::Warning>,
) -> rm_pressure_uncertain {
    let mut u = rm_pressure_uncertain {
        value,
        std_dev,
        warning_kind: RM_PRESSURE_WARN_NONE,
        warning_input: [0; 48],
    };
    if let Some(w) = warning {
        u.warning_kind = match w.kind {
            WarningKind::NearLimit => RM_PRESSURE_WARN_NEAR_LIMIT,
            _ => RM_PRESSURE_WARN_OUTSIDE_CALIBRATION,
        };
        put_text(&mut u.warning_input, &w.input);
    }
    u
}
