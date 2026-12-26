//! The config text of `spec/settings.md` sections 3 and 4.
//!
//! One parser serves the `.yml` form and the `.env` form. It knows no field: it reads the table of
//! keys in the module `settings`. It does not allocate memory, read a file or read the environment.
#![expect(
    clippy::indexing_slicing,
    reason = "numeric kernels index fixed-size arrays and slices whose lengths the callers fix"
)]

use crate::settings::{NUM_TABLE, NumEntry, SET_TABLE, SetEntry, Settings, num_entry, set_entry};
use crate::uncertain::Measured;
use core::fmt;

/// The prefix of the names of environment variables.
const ENV_PREFIX: &str = "RICEMATH_PRESSURE_";
/// The name of the section in a `.yml` file.
const SECTION: &str = "pressure";
/// The longest key (bytes).
const MAX_KEY: usize = 96;

/// The kind of a config error.
///
/// ```
/// use ricemath_pressure::config::ConfigErrorKind;
/// assert_eq!(ConfigErrorKind::BadNumber.to_string(), "not a finite number");
/// ```
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[non_exhaustive]
pub enum ConfigErrorKind {
    /// The key is not a key of this library.
    UnknownKey,
    /// The name of a set is not a named set of that field.
    UnknownSet,
    /// The value is not a finite number.
    BadNumber,
    /// The value is outside its range.
    OutOfRange,
    /// A standard deviation is negative.
    NegativeStdDev,
    /// The text is not in the accepted form.
    BadSyntax,
    /// A block is deeper than two levels below the section.
    TooDeep,
    /// A key occurs two times.
    DuplicateKey,
    /// The section occurs two times.
    DuplicateSection,
    /// Correct YAML that is outside the accepted subset (a list, an anchor, a flow mapping).
    NotSupported,
}

impl fmt::Display for ConfigErrorKind {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(match self {
            Self::UnknownKey => "unknown key",
            Self::UnknownSet => "unknown named set",
            Self::BadNumber => "not a finite number",
            Self::OutOfRange => "value outside its range",
            Self::NegativeStdDev => "negative standard deviation",
            Self::BadSyntax => "bad syntax",
            Self::TooDeep => "block is deeper than two levels",
            Self::DuplicateKey => "key occurs two times",
            Self::DuplicateSection => "section occurs two times",
            Self::NotSupported => "correct YAML outside the supported subset",
        })
    }
}

/// An error of the config text, with the line and the byte range of the wrong key or value.
///
/// ```
/// use ricemath_pressure::settings::Settings;
/// let e = Settings::from_yaml("pressure:\n  constants.gravity: 1\n").unwrap_err();
/// assert_eq!((e.line, e.start, e.end), (2, 12, 29));
/// assert_eq!(e.to_string(), "line 2: unknown key");
/// ```
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ConfigError {
    /// The kind of the error.
    pub kind: ConfigErrorKind,
    /// The line (the first line is 1; 0 for a call of `set`).
    pub line: u32,
    /// The first byte of the wrong text.
    pub start: u32,
    /// The byte after the last byte of the wrong text.
    pub end: u32,
}

impl fmt::Display for ConfigError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "line {}: {}", self.line, self.kind)
    }
}

#[cfg(feature = "std")]
impl core::error::Error for ConfigError {}

/// A key on the stack (no memory allocation). It holds ASCII only.
#[derive(Clone, Copy)]
struct Key {
    buf: [u8; MAX_KEY],
    len: usize,
}

impl Key {
    const fn new() -> Self {
        Self {
            buf: [0; MAX_KEY],
            len: 0,
        }
    }
    fn push(&mut self, byte: u8) -> bool {
        if self.len == MAX_KEY || !byte.is_ascii() {
            return false;
        }
        self.buf[self.len] = byte;
        self.len += 1;
        true
    }
    fn push_str(&mut self, s: &str) -> bool {
        s.bytes().all(|b| self.push(b))
    }
    fn as_str(&self) -> &str {
        core::str::from_utf8(&self.buf[..self.len]).unwrap_or("")
    }
}

#[derive(Clone, Copy)]
struct Span {
    start: u32,
    end: u32,
}

/// One `key: value` of the text.
struct Item<'a> {
    key: Key,
    value: &'a str,
    line: u32,
    key_span: Span,
    value_span: Span,
}

trait Source<'a> {
    fn next_item(&mut self) -> Result<Option<Item<'a>>, ConfigError>;
}

fn offset(text: &str, part: &str) -> u32 {
    let at = (part.as_ptr() as usize).wrapping_sub(text.as_ptr() as usize);
    u32::try_from(at).unwrap_or(u32::MAX)
}

fn span_of(text: &str, part: &str) -> Span {
    let start = offset(text, part);
    Span {
        start,
        end: start.saturating_add(u32::try_from(part.len()).unwrap_or(u32::MAX)),
    }
}

fn fail(kind: ConfigErrorKind, line: u32, span: Span) -> ConfigError {
    ConfigError {
        kind,
        line,
        start: span.start,
        end: span.end,
    }
}

// ---------------------------------------------------------------- the `.yml` form

#[derive(Clone, Copy, PartialEq, Eq)]
enum Mode {
    Before,
    In,
    Ignored,
}

#[derive(Clone, Copy)]
struct Pending {
    line: u32,
    span: Span,
    level2: bool,
}

struct YamlSource<'a> {
    text: &'a str,
    pos: usize,
    line: u32,
    mode: Mode,
    seen_section: bool,
    seen_content: bool,
    l1: usize,
    l2: usize,
    parent: Option<Key>,
    pending: Option<Pending>,
}

struct Kv<'a> {
    key: &'a str,
    value: &'a str,
    block: bool,
}

fn find_colon(s: &str) -> Option<usize> {
    let b = s.as_bytes();
    (0..b.len()).find(|&i| b[i] == b':' && (i + 1 == b.len() || b[i + 1] == b' '))
}

fn is_word_byte(b: u8) -> bool {
    b.is_ascii_alphanumeric() || matches!(b, b'_' | b'.' | b'+' | b'-')
}

impl<'a> YamlSource<'a> {
    fn new(text: &'a str) -> Self {
        Self {
            text,
            pos: 0,
            line: 0,
            mode: Mode::Before,
            seen_section: false,
            seen_content: false,
            l1: 0,
            l2: 0,
            parent: None,
            pending: None,
        }
    }

    #[expect(
        clippy::too_many_lines,
        reason = "one parser of the key and value rules of spec/settings.md 3.1"
    )]
    fn parse_kv(&self, content: &'a str) -> Result<Kv<'a>, ConfigError> {
        let line = self.line;
        let whole = span_of(self.text, content);
        let colon =
            find_colon(content).ok_or_else(|| fail(ConfigErrorKind::BadSyntax, line, whole))?;
        let key = &content[..colon];
        let unsupported = |c: u8| {
            matches!(
                c,
                b'"' | b'\''
                    | b'&'
                    | b'*'
                    | b'!'
                    | b'?'
                    | b'{'
                    | b'['
                    | b'|'
                    | b'>'
                    | b'%'
                    | b'@'
                    | b'`'
            )
        };
        match key.as_bytes().first() {
            None => return Err(fail(ConfigErrorKind::BadSyntax, line, whole)),
            Some(&c) if unsupported(c) => {
                return Err(fail(ConfigErrorKind::NotSupported, line, whole));
            }
            Some(_) => {}
        }
        if !key.bytes().all(is_word_byte) {
            return Err(fail(
                ConfigErrorKind::BadSyntax,
                line,
                span_of(self.text, key),
            ));
        }
        let after = &content[colon + 1..];
        let v = after.trim_start_matches(' ');
        if v.is_empty() || v.starts_with('#') {
            return Ok(Kv {
                key,
                value: &v[..0],
                block: true,
            });
        }
        let first = v.as_bytes()[0];
        if first == b'"' || first == b'\'' {
            let inner = &v[1..];
            let close = inner
                .find(char::from(first))
                .ok_or_else(|| fail(ConfigErrorKind::BadSyntax, line, span_of(self.text, v)))?;
            let rest = &inner[close + 1..];
            let tail = rest.trim_start_matches(' ');
            if !(tail.is_empty() || (tail.len() < rest.len() && tail.starts_with('#'))) {
                return Err(fail(
                    ConfigErrorKind::BadSyntax,
                    line,
                    span_of(self.text, v),
                ));
            }
            return Ok(Kv {
                key,
                value: &inner[..close],
                block: false,
            });
        }
        if unsupported(first) {
            return Err(fail(
                ConfigErrorKind::NotSupported,
                line,
                span_of(self.text, v),
            ));
        }
        let end = v.find(" #").unwrap_or(v.len());
        let value = v[..end].trim_end();
        // A `/` marks a fraction (`spec/exact.md` section 4); the number reader refuses a bad one.
        let fraction = value.contains('/');
        if !value
            .bytes()
            .all(|b| is_word_byte(b) || b == b'/' || (fraction && b == b' '))
        {
            return Err(fail(
                ConfigErrorKind::BadSyntax,
                line,
                span_of(self.text, value),
            ));
        }
        Ok(Kv {
            key,
            value,
            block: false,
        })
    }

    fn item(&self, key: Key, kv: &Kv<'a>, key_part: &'a str) -> Item<'a> {
        Item {
            key,
            value: kv.value,
            line: self.line,
            key_span: span_of(self.text, key_part),
            value_span: span_of(self.text, kv.value),
        }
    }
}

impl<'a> Source<'a> for YamlSource<'a> {
    #[expect(
        clippy::too_many_lines,
        reason = "one state machine: the line rules of spec/settings.md 3.1"
    )]
    fn next_item(&mut self) -> Result<Option<Item<'a>>, ConfigError> {
        loop {
            if self.pos >= self.text.len() {
                if let Some(p) = self.pending.take() {
                    return Err(fail(ConfigErrorKind::BadSyntax, p.line, p.span));
                }
                return Ok(None);
            }
            let from = &self.text[self.pos..];
            let (raw, advance) = match from.find('\n') {
                Some(i) => (&from[..i], i + 1),
                None => (from, from.len()),
            };
            self.pos += advance;
            self.line += 1;
            let raw = raw.strip_suffix('\r').unwrap_or(raw);
            let content = raw.trim_start_matches([' ', '\t']);
            let indent_text = &raw[..raw.len() - content.len()];
            let content = content.trim_end();
            if content.is_empty() || content.starts_with('#') {
                continue;
            }
            let whole = span_of(self.text, content);
            if indent_text.contains('\t') {
                if self.mode == Mode::In {
                    return Err(fail(ConfigErrorKind::BadSyntax, self.line, whole));
                }
                continue;
            }
            let indent = indent_text.len();
            if !self.seen_content && content == "---" {
                self.seen_content = true;
                continue;
            }
            self.seen_content = true;
            if indent == 0 {
                if let Some(p) = self.pending.take() {
                    return Err(fail(ConfigErrorKind::BadSyntax, p.line, p.span));
                }
                let Some(colon) = find_colon(content) else {
                    if self.mode != Mode::In {
                        continue;
                    }
                    let kind = if content.starts_with('-') {
                        ConfigErrorKind::NotSupported
                    } else {
                        ConfigErrorKind::BadSyntax
                    };
                    return Err(fail(kind, self.line, whole));
                };
                if &content[..colon] != SECTION {
                    self.mode = Mode::Ignored;
                    continue;
                }
                if self.seen_section {
                    return Err(fail(
                        ConfigErrorKind::DuplicateSection,
                        self.line,
                        span_of(self.text, &content[..colon]),
                    ));
                }
                let v = content[colon + 1..].trim_start();
                if !(v.is_empty() || v.starts_with('#')) {
                    let kind = if v.starts_with('{') || v.starts_with('[') {
                        ConfigErrorKind::NotSupported
                    } else {
                        ConfigErrorKind::BadSyntax
                    };
                    return Err(fail(kind, self.line, whole));
                }
                self.seen_section = true;
                self.mode = Mode::In;
                self.l1 = 0;
                self.l2 = 0;
                self.parent = None;
                continue;
            }
            if self.mode != Mode::In {
                continue;
            }
            if content == "-" || content.starts_with("- ") {
                return Err(fail(ConfigErrorKind::NotSupported, self.line, whole));
            }
            if let Some(p) = self.pending.take() {
                if p.level2 {
                    let kind = if indent > self.l2 {
                        ConfigErrorKind::TooDeep
                    } else {
                        ConfigErrorKind::BadSyntax
                    };
                    return Err(if indent > self.l2 {
                        fail(kind, self.line, whole)
                    } else {
                        fail(kind, p.line, p.span)
                    });
                }
                if indent <= self.l1 {
                    return Err(fail(ConfigErrorKind::BadSyntax, p.line, p.span));
                }
            }
            if self.l1 == 0 {
                self.l1 = indent;
            }
            if indent == self.l1 {
                let kv = self.parse_kv(content)?;
                let mut key = Key::new();
                if !key.push_str(kv.key) {
                    return Err(fail(
                        ConfigErrorKind::UnknownKey,
                        self.line,
                        span_of(self.text, kv.key),
                    ));
                }
                self.l2 = 0;
                if kv.block {
                    self.parent = Some(key);
                    self.pending = Some(Pending {
                        line: self.line,
                        span: span_of(self.text, kv.key),
                        level2: false,
                    });
                    continue;
                }
                self.parent = None;
                return Ok(Some(self.item(key, &kv, kv.key)));
            }
            if indent < self.l1 {
                return Err(fail(ConfigErrorKind::BadSyntax, self.line, whole));
            }
            let Some(mut key) = self.parent else {
                return Err(fail(ConfigErrorKind::BadSyntax, self.line, whole));
            };
            if self.l2 == 0 {
                self.l2 = indent;
            }
            if indent > self.l2 {
                return Err(fail(ConfigErrorKind::TooDeep, self.line, whole));
            }
            if indent < self.l2 {
                return Err(fail(ConfigErrorKind::BadSyntax, self.line, whole));
            }
            let kv = self.parse_kv(content)?;
            if !(key.push(b'.') && key.push_str(kv.key)) {
                return Err(fail(
                    ConfigErrorKind::UnknownKey,
                    self.line,
                    span_of(self.text, kv.key),
                ));
            }
            if kv.block {
                self.pending = Some(Pending {
                    line: self.line,
                    span: span_of(self.text, kv.key),
                    level2: true,
                });
                continue;
            }
            return Ok(Some(self.item(key, &kv, kv.key)));
        }
    }
}

// ---------------------------------------------------------------- the `.env` form

struct EnvSource<'a> {
    text: &'a str,
    pos: usize,
    line: u32,
}

/// The key of a variable name (the part after the prefix): lower case, `__` is `.`.
fn env_key(rest: &str) -> Option<Key> {
    let b = rest.as_bytes();
    if b.is_empty() {
        return None;
    }
    let mut key = Key::new();
    let mut i = 0;
    while i < b.len() {
        let c = b[i];
        if !(c.is_ascii_alphanumeric() || c == b'_') {
            return None;
        }
        let ok = if c == b'_' && b.get(i + 1) == Some(&b'_') {
            i += 1;
            key.push(b'.')
        } else {
            key.push(c.to_ascii_lowercase())
        };
        if !ok {
            return None;
        }
        i += 1;
    }
    Some(key)
}

impl<'a> Source<'a> for EnvSource<'a> {
    fn next_item(&mut self) -> Result<Option<Item<'a>>, ConfigError> {
        loop {
            if self.pos >= self.text.len() {
                return Ok(None);
            }
            let from = &self.text[self.pos..];
            let (raw, advance) = match from.find('\n') {
                Some(i) => (&from[..i], i + 1),
                None => (from, from.len()),
            };
            self.pos += advance;
            self.line += 1;
            let line = raw.trim();
            if line.is_empty() || line.starts_with('#') {
                continue;
            }
            let body = line.strip_prefix("export ").map_or(line, str::trim_start);
            let (name, val, has_eq) = match body.find('=') {
                Some(i) => (body[..i].trim_end(), &body[i + 1..], true),
                None => (body, "", false),
            };
            let Some(rest) = name.strip_prefix(ENV_PREFIX) else {
                continue;
            };
            let key_span = span_of(self.text, name);
            if !has_eq {
                return Err(fail(ConfigErrorKind::BadSyntax, self.line, key_span));
            }
            let key = env_key(rest)
                .ok_or_else(|| fail(ConfigErrorKind::UnknownKey, self.line, key_span))?;
            let mut value = val.trim();
            if let Some(&q) = value
                .as_bytes()
                .first()
                .filter(|&&c| c == b'"' || c == b'\'')
            {
                let inner = &value[1..];
                if inner.as_bytes().last() != Some(&q) || value.len() < 2 {
                    return Err(fail(
                        ConfigErrorKind::BadSyntax,
                        self.line,
                        span_of(self.text, value),
                    ));
                }
                value = &inner[..inner.len() - 1];
            }
            return Ok(Some(Item {
                key,
                value,
                line: self.line,
                key_span,
                value_span: span_of(self.text, value),
            }));
        }
    }
}

// ---------------------------------------------------------------- the generic part

enum Op<'a> {
    Select(&'static SetEntry, &'a str),
    Value(&'static NumEntry, f64),
    Sd(&'static NumEntry, f64),
}

/// The fraction form `p/q` of a number: an optional sign, digits, `/`, digits (`spec/exact.md` section 4).
fn parse_fraction(text: &str) -> Option<f64> {
    let (p, q) = text.split_once('/')?;
    let (negative, p) = match p.as_bytes().first() {
        Some(b'-') => (true, &p[1..]),
        Some(b'+') => (false, &p[1..]),
        _ => (false, p),
    };
    let digits = |s: &str| -> Option<i64> {
        if s.is_empty() || !s.bytes().all(|b| b.is_ascii_digit()) {
            return None;
        }
        let mut n: i64 = 0;
        for b in s.bytes() {
            n = n.checked_mul(10)?.checked_add(i64::from(b - b'0'))?;
        }
        Some(n)
    };
    let num = digits(p)?;
    crate::exact::fraction(if negative { -num } else { num }, digits(q)?)
}

/// The one reader of the number text, for a value and for a `_sd` line, in the `.yml` and the `.env` form.
/// A text with a `/` is a fraction; each other text is a decimal number.
fn parse_number(text: &str) -> Option<f64> {
    if text.contains('/') {
        return parse_fraction(text);
    }
    text.parse::<f64>().ok().filter(|v| v.is_finite())
}

/// Reads the meaning of one item and checks it. The settings are not changed.
fn classify<'a>(item: &Item<'a>) -> Result<Op<'a>, ConfigError> {
    let key = item.key.as_str();
    let on_value = |kind| fail(kind, item.line, item.value_span);
    if let Some(entry) = num_entry(key) {
        let v = parse_number(item.value).ok_or_else(|| on_value(ConfigErrorKind::BadNumber))?;
        if !entry.in_range(v) {
            return Err(on_value(ConfigErrorKind::OutOfRange));
        }
        return Ok(Op::Value(entry, v));
    }
    if let Some(entry) = key.strip_suffix("_sd").and_then(num_entry) {
        let v = parse_number(item.value).ok_or_else(|| on_value(ConfigErrorKind::BadNumber))?;
        if v < 0.0 {
            return Err(on_value(ConfigErrorKind::NegativeStdDev));
        }
        return Ok(Op::Sd(entry, v));
    }
    if let Some(entry) = set_entry(key).or_else(|| key.strip_suffix(".set").and_then(set_entry)) {
        let mut scratch = Settings::DEFAULT;
        if !(entry.select)(&mut scratch, item.value) {
            return Err(on_value(ConfigErrorKind::UnknownSet));
        }
        return Ok(Op::Select(entry, item.value));
    }
    Err(fail(ConfigErrorKind::UnknownKey, item.line, item.key_span))
}

fn apply_op(settings: &mut Settings, op: &Op<'_>) {
    match op {
        Op::Select(entry, name) => {
            let _ = (entry.select)(settings, name);
        }
        Op::Value(entry, v) => (entry.put)(settings, Measured::exact(*v)),
        Op::Sd(entry, sd) => {
            let old = (entry.get)(settings);
            (entry.put)(settings, Measured::from_parts(old.value(), *sd));
        }
    }
}

/// Applies a text in four passes: check everything, select sets, set values, set standard deviations.
/// A set is replaced before its coefficients change, and a value without `_sd` is exact (rules 5 and 6).
fn apply_text<'a, S: Source<'a>>(
    settings: &mut Settings,
    make: impl Fn() -> S,
    check_duplicates: bool,
) -> Result<usize, ConfigError> {
    let mut count = 0usize;
    let mut source = make();
    while let Some(item) = source.next_item()? {
        classify(&item)?;
        if check_duplicates {
            let mut earlier = make();
            for _ in 0..count {
                if let Some(p) = earlier.next_item()? {
                    if p.key.as_str() == item.key.as_str() {
                        return Err(fail(
                            ConfigErrorKind::DuplicateKey,
                            item.line,
                            item.key_span,
                        ));
                    }
                }
            }
        }
        count += 1;
    }
    let mut work = *settings;
    for pass in 0..3 {
        let mut source = make();
        while let Some(item) = source.next_item()? {
            let op = classify(&item)?;
            let wanted = match &op {
                Op::Select(..) => 0,
                Op::Value(..) => 1,
                Op::Sd(..) => 2,
            };
            if wanted == pass {
                apply_op(&mut work, &op);
            }
        }
    }
    *settings = work;
    Ok(count)
}

impl Settings {
    /// Applies the text of a `.yml` file; returns the number of `key: value` lines applied.
    ///
    /// # Errors
    /// A [`ConfigError`] with the line and byte range. The settings are not changed when it fails.
    ///
    /// ```
    /// use ricemath_pressure::settings::Settings;
    /// let mut s = Settings::DEFAULT;
    /// let n = s.apply_yaml("pressure:\n  constants.speed_of_light: 3e8\n").unwrap();
    /// assert_eq!(n, 1);
    /// assert_eq!(s.get("constants.speed_of_light").unwrap().value(), 3e8);
    /// ```
    pub fn apply_yaml(&mut self, text: &str) -> Result<usize, ConfigError> {
        apply_text(self, || YamlSource::new(text), true)
    }

    /// Applies the text of a `.env` file; returns the number of lines applied.
    ///
    /// # Errors
    /// A [`ConfigError`]. The settings are not changed when it fails.
    ///
    /// ```
    /// use ricemath_pressure::settings::Settings;
    /// let mut s = Settings::DEFAULT;
    /// let n = s.apply_env_text("RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT=3e8\nPATH=/bin\n").unwrap();
    /// assert_eq!(n, 1);
    /// ```
    pub fn apply_env_text(&mut self, text: &str) -> Result<usize, ConfigError> {
        apply_text(
            self,
            || EnvSource {
                text,
                pos: 0,
                line: 0,
            },
            false,
        )
    }

    /// Applies one environment variable; returns `false` when the name is not for this library.
    ///
    /// # Errors
    /// A [`ConfigError`] (line 0) for a name of this library with a bad key or value.
    ///
    /// ```
    /// use ricemath_pressure::settings::Settings;
    /// let mut s = Settings::DEFAULT;
    /// assert!(s.apply_env_var("RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT", "3e8").unwrap());
    /// assert!(!s.apply_env_var("HOME", "/root").unwrap());
    /// ```
    pub fn apply_env_var(&mut self, name: &str, value: &str) -> Result<bool, ConfigError> {
        let Some(rest) = name.strip_prefix(ENV_PREFIX) else {
            return Ok(false);
        };
        let key_span = span_of(name, name);
        let key = env_key(rest).ok_or_else(|| fail(ConfigErrorKind::UnknownKey, 0, key_span))?;
        let item = Item {
            key,
            value,
            line: 0,
            key_span,
            value_span: span_of(value, value),
        };
        let op = classify(&item)?;
        apply_op(self, &op);
        Ok(true)
    }

    /// The defaults, then [`Settings::apply_yaml`].
    ///
    /// # Errors
    /// The error of `apply_yaml`.
    ///
    /// ```
    /// use ricemath_pressure::settings::Settings;
    /// let s = Settings::from_yaml("pressure:\n  constants: codata2022\n").unwrap();
    /// assert_eq!(s, Settings::DEFAULT);
    /// ```
    pub fn from_yaml(text: &str) -> Result<Self, ConfigError> {
        let mut s = Self::DEFAULT;
        s.apply_yaml(text)?;
        Ok(s)
    }

    /// The full settings as config text. `from_yaml` of this text gives equal settings
    /// (a set with a key that the user made up is written with that key and is not read back).
    ///
    /// ```
    /// use ricemath_pressure::settings::Settings;
    /// let text = Settings::DEFAULT.yaml().to_string();
    /// assert!(text.starts_with("pressure:\n"));
    /// assert_eq!(Settings::from_yaml(&text).unwrap(), Settings::DEFAULT);
    /// ```
    #[must_use]
    pub fn yaml(&self) -> impl fmt::Display + '_ {
        YamlText(self)
    }

    /// FNV-1a (64 bit) of the bytes of [`Settings::yaml`]. It identifies a set of settings; it is not a security hash.
    ///
    /// ```
    /// use ricemath_pressure::settings::Settings;
    /// let a = Settings::DEFAULT;
    /// let mut b = a;
    /// b.apply_yaml("pressure:\n  constants.speed_of_light: 3e8\n").unwrap();
    /// assert_eq!(a.fingerprint(), Settings::DEFAULT.fingerprint());
    /// assert_ne!(a.fingerprint(), b.fingerprint());
    /// ```
    #[must_use]
    pub fn fingerprint(&self) -> u64 {
        use fmt::Write;
        struct Fnv(u64);
        impl Write for Fnv {
            fn write_str(&mut self, s: &str) -> fmt::Result {
                for b in s.bytes() {
                    self.0 ^= u64::from(b);
                    self.0 = self.0.wrapping_mul(0x0000_0100_0000_01b3);
                }
                Ok(())
            }
        }
        let mut h = Fnv(0xcbf2_9ce4_8422_2325);
        let _ = write!(h, "{}", self.yaml());
        h.0
    }
}

struct YamlText<'a>(&'a Settings);

/// A stack buffer for the shortest decimal text of a number.
struct Digits {
    buf: [u8; 40],
    len: usize,
}

impl fmt::Write for Digits {
    fn write_str(&mut self, s: &str) -> fmt::Result {
        let end = self.len + s.len();
        self.buf
            .get_mut(self.len..end)
            .ok_or(fmt::Error)?
            .copy_from_slice(s.as_bytes());
        self.len = end;
        Ok(())
    }
}

/// The fraction that `yaml()` writes for an exact value (`spec/exact.md` section 4 rule 5), or `None`.
fn written_fraction(v: f64) -> Option<(i64, i64)> {
    use fmt::Write;
    if !v.is_finite() || libm::trunc(v).to_bits() == v.to_bits() {
        return None;
    }
    let mut text = Digits {
        buf: [0; 40],
        len: 0,
    };
    write!(text, "{v:e}").ok()?;
    let mantissa = text.buf[..text.len].split(|&b| b == b'e').next()?;
    if mantissa.iter().filter(|b| b.is_ascii_digit()).count() <= 15 {
        return None;
    }
    for q in 2..=100_000_i64 {
        #[expect(
            clippy::cast_precision_loss,
            reason = "q is at most 100000: the cast is exact"
        )]
        let scaled = libm::round(v * q as f64);
        if scaled.abs() >= 9.0e15 {
            return None;
        }
        #[expect(
            clippy::cast_possible_truncation,
            reason = "scaled is an integer below 2^53"
        )]
        let p = scaled as i64;
        if crate::exact::fraction(p, q) == Some(v) {
            return Some((p, q));
        }
    }
    None
}

fn write_number(
    f: &mut fmt::Formatter<'_>,
    indent: &str,
    name: &str,
    m: Measured<f64>,
    cite: &str,
) -> fmt::Result {
    write!(f, "{indent}{name}: ")?;
    match (m.std_dev() == 0.0)
        .then(|| written_fraction(m.value()))
        .flatten()
    {
        Some((p, q)) => write!(f, "{p}/{q}")?,
        None => write!(f, "{}", m.value())?,
    }
    writeln!(f, "  # {cite}")?;
    if m.std_dev() != 0.0 {
        writeln!(f, "{indent}{name}_sd: {}  # {cite}", m.std_dev())?;
    }
    Ok(())
}

impl fmt::Display for YamlText<'_> {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        let s = self.0;
        writeln!(f, "{SECTION}:")?;
        for e in NUM_TABLE.iter().filter(|e| !e.key.contains('.')) {
            let cite = Settings::info()
                .iter()
                .find(|i| i.key == e.key)
                .map_or("", |i| i.citation);
            write_number(f, "  ", e.key, (e.get)(s), cite)?;
        }
        for set in SET_TABLE {
            let cite = (set.current)(s);
            writeln!(f, "  {}:  # {cite}", set.key)?;
            writeln!(f, "    set: {cite}  # {cite}")?;
            for e in NUM_TABLE {
                if let Some(name) = e
                    .key
                    .strip_prefix(set.key)
                    .and_then(|r| r.strip_prefix('.'))
                {
                    write_number(f, "    ", name, (e.get)(s), cite)?;
                }
            }
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::{parse_number, written_fraction};

    #[test]
    fn written_fraction_rules() {
        assert_eq!(written_fraction(1.0 / 3.0), Some((1, 3)));
        assert_eq!(written_fraction(743.0 / 336.0), Some((743, 336)));
        assert_eq!(written_fraction(46.0 / 25515.0), Some((46, 25515)));
        assert_eq!(written_fraction(-1.0 / 3.0), Some((-1, 3)));
        assert_eq!(written_fraction(0.1), None);
        assert_eq!(written_fraction(6.91), None);
        assert_eq!(written_fraction(-0.2), None);
        assert_eq!(written_fraction(3.0), None);
        assert_eq!(written_fraction(f64::NAN), None);
        assert_eq!(parse_number("-1/5"), Some(-0.2));
        assert_eq!(parse_number("+1/5"), Some(0.2));
        assert_eq!(parse_number("1/ 5"), None);
        assert_eq!(parse_number("/5"), None);
        assert_eq!(parse_number("1/"), None);
        assert_eq!(parse_number("99999999999999999999/1"), None);
    }
}
