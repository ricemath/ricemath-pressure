"""Generate replay input sources; stage under tools/oracle to run. No stored results."""

import csv
import re
import shutil
import struct
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def bits(value: float) -> str:
    """Encode a binary64 input."""
    return struct.pack(">d", value).hex()


def fractions() -> list[tuple[int, int]]:
    """Read only input columns, then include Rust exact-test boundaries."""
    with (ROOT / "tests/fixtures/exact_numbers.tsv").open() as file:
        rows = list(csv.reader(file, delimiter="\t"))[1:]
    limit = 1 << 53
    return [(int(r[1]), int(r[2])) for r in rows if r[1] != "-"] + [
        (1, 0),
        (1, -3),
        (-(1 << 63), 1),
        (1, -(1 << 63)),
        ((1 << 63) - 1, 1),
        (limit + 1, 1),
        (1, limit + 1),
        (-limit - 1, 1),
        (0, 5),
        (-limit, 1),
        (1, -1),
        (1, 2),
    ]


def fixture_rows(name: str) -> list[list[float]]:
    """Read the batch test's existing fixture input columns."""
    rows = []
    for fixture in ["piping", "thickness"]:
        with (ROOT / f"tests/data/{fixture}.tsv").open() as file:
            for row in csv.reader(file, delimiter="\t"):
                if row[0] == name.removesuffix("_batch"):
                    values = [float(x) for x in row[3].split(";")]
                    if values not in rows:
                        rows.append(values)
    return rows


def batch_cases(name: str, size: int) -> list[tuple[list[list[float]], int]]:
    """Cover fixtures, every argument boundary, and Rust batch unit-test edges."""
    rows = fixture_rows(name)
    baseline = rows[0]
    cases = [([[row[k] for row in rows] for k in range(size)], len(rows))]
    edges = [
        float("nan"),
        float("inf"),
        -float("inf"),
        -1.0,
        -0.0,
        0.0,
        float.fromhex("0x1p-1074"),
        float.fromhex("0x1.fffffffffffffp1023"),
    ]
    for k in range(size):
        cols = [[x] * len(edges) for x in baseline]
        cols[k] = edges.copy()
        cases.append((cols, len(edges)))
        for found in [0, 4, 6]:
            cols = [[x] * 5 for x in baseline]
            cols[k] = [baseline[k]] * found
            cases.append((cols, 5))
    cases.extend(
        ([[rows[i % len(rows)][k] for i in range(n)] for k in range(size)], n)
        for n in [0, 1, 63, 64, 65, 200]
    )
    bad_arg = 4 if "bending" in name else 1
    for value in [float("nan"), float("inf"), -float("inf"), -1.0 - abs(baseline[bad_arg])]:
        cols = [[x] * 200 for x in baseline]
        for index in [0, 63, 64, 65, 199]:
            cols[bad_arg][index] = value
        cases.append((cols, 200))
    cols = [[x] * 130 for x in baseline]
    cols[bad_arg][70], cols[bad_arg][100] = float("inf"), float("nan")
    return [
        *cases,
        (cols, 130),
        ([[0.0] for _ in baseline], 1),
        ([[float("nan")] for _ in baseline], 1),
        ([[x] * 5 for x in baseline], 6),
    ]


def column(values: list[float]) -> str:
    """Emit a compact Rust input vector, with stable tie breaking."""
    if not values:
        return "vec![]"
    base = max(dict.fromkeys(values), key=values.count)
    if len(values) <= 10:
        return "vec![" + ",".join(f"f64::from_bits(0x{bits(x)})" for x in values) + "]"
    changes = "".join(
        f"v[{i}] = f64::from_bits(0x{bits(x)});"
        for i, x in enumerate(values)
        if bits(x) != bits(base)
    )
    vector = f"vec![f64::from_bits(0x{bits(base)}); {len(values)}]"
    return f"{{ let mut v = {vector}; {changes} v }}" if changes else vector


def key_source(key: str) -> str:
    """Emit a complete input identity without storing a numeric result."""
    parts = []
    for field in key.split("\t"):
        values = field.split(",")
        if len(values) > 10:
            base = max(dict.fromkeys(values), key=values.count)
            edits = ", ".join(f'({i}, "{x}")' for i, x in enumerate(values) if x != base)
            parts.append(f'cells("{base}", {len(values)}, [{edits}])')
        else:
            parts.append('"' + field + '"')
    return "std.text.join([" + ", ".join(parts) + '], "\\t"),'


def seed_cases(rust: list[str], keys: list[str]) -> None:
    """Emit fraction, kernel, and all error reason calls."""
    for index, (num, den) in enumerate(fractions()):
        key = f"fraction\t{index}\t{num}\t{den}"
        keys.append(key)
        rust.append(
            f'println!("{key}\\t{{}}", fraction({num}, {den}).map_or_else('
            '|| "None".into(), |x| format!("{:016x}", x.to_bits())));'
        )
    for index in range(3):
        key = f"batch_kernel\t{index}"
        keys.append(key)
        rust.append(f'println!("{key}\\t{{}}", batch_kernel());')
    for kind, field in [
        ("OutOfRange", "argument"),
        ("NotFinite", "argument"),
        ("BadSetting", "setting"),
    ]:
        key = f"{kind}\t0\tinput"
        keys.append(key)
        rust.append(f'println!("{key}\\t{{}}", Error::{kind} {{ {field}: "input" }});')
    keys.append("LengthMismatch\t0\tr\t2\t1")
    rust.append(
        'println!("LengthMismatch\\t0\\tr\\t2\\t1\\t{}", '
        'BatchError::LengthMismatch { argument: "r", expected: 2, found: 1 });'
    )


def emit_batch(name: str, size: int, rust: list[str], keys: list[str]) -> str:
    """Emit Rust calls and native Blood dispatch, without evaluation in Python."""
    for index, (cols, n) in enumerate(batch_cases(name, size)):
        keys.append(
            f"{name}\t{index}\t" + "\t".join(",".join(map(bits, c)) for c in cols) + f"\t{n}"
        )
        rust.append(
            "{ "
            + " ".join(f"let c{k} = {column(c)};" for k, c in enumerate(cols))
            + f" let mut out = vec![7.0; {n}]; let r = {name}("
            + ",".join(f"&c{k}" for k in range(size))
            + ", &mut out);"
            + f' println!("{name}\\t{index}'
            + "\\t{}" * (size + 2)
            + '", '
            + ",".join(f"floats(&c{k})" for k in range(size))
            + f", {n}, result(r, &out)); }}"
        )
    return (
        f'        "{name}" => {{\n'
        f"            if c.len() != {size + 4} {{ fail .Invalid }}\n"
        + "".join(f"            let a{k} = decode_list(c[{k + 2}])?\n" for k in range(size))
        + f"            let out = Vec.filled<f64>(decimal(c[{size + 2}])?, 7.0)\n"
        + f"            let r = try ricemath_pressure.batch.{name}("
        + ", ".join(f"a{k}" for k in range(size))
        + ", mut out.items.slice_mut(0, out.len()))\n"
        "            batch_result(r, out)\n        },"
    )


def generate() -> None:
    """Write sources; the example alone computes the numeric results."""
    rust = [
        "//! Generated input cases by blood/oracle/replay.py; results come only from Rust.",
        "#![expect(clippy::print_stdout, clippy::indexing_slicing, clippy::unreadable_literal,",
        "clippy::wildcard_imports, clippy::unreachable, clippy::too_many_lines,",
        'reason = "generated inputs use fixed indices and bit literals; new errors must stop")]',
        "use ricemath_pressure::{batch::*, exact::fraction, Error};",
        'fn floats(v: &[f64]) -> String { v.iter().map(|x| format!("{:016x}", x.to_bits()))',
        '.collect::<Vec<_>>().join(",") }',
        "fn error(e: Error) -> String { match e {",
        'Error::OutOfRange { argument } => format!("OutOfRange:{argument}"),',
        'Error::NotFinite { argument } => format!("NotFinite:{argument}"),',
        'Error::BadSetting { setting } => format!("BadSetting:{setting}"),',
        '_ => unreachable!("new error needs replay coverage"), } }',
        "fn result(r: Result<Option<ElementError>, BatchError>, out: &[f64]) -> String {",
        'let status = match r { Ok(None) => "None".into(),',
        'Ok(Some(e)) => format!("ElementError:{}:{}", e.index, error(e.error)),',
        "Err(BatchError::LengthMismatch { argument, expected, found }) =>",
        'format!("LengthMismatch:{argument}:{expected}:{found}"),',
        '_ => unreachable!("new batch error needs replay coverage"), };',
        'format!("{}|{status}", floats(out)) }',
        "#[rustfmt::skip]",
        "fn main() {",
    ]
    keys: list[str] = []
    seed_cases(rust, keys)
    signatures = re.findall(
        r"pub fn (\w+_batch)\(\s*(.*?)\) ->", (ROOT / "src/batch.rs").read_text(), re.DOTALL
    )
    dispatch = [
        emit_batch(name, len(re.findall(r"\w+: &\[f64\]", sig)), rust, keys)
        for name, sig in signatures
    ]
    coverage = [
        "namespace check",
        "",
        "// Generated input identities only; no expected numeric results.",
        "priv fn cells(base: str, n: u64, edits: [(u64, str)]) -> str {",
        "    let v = Vec.filled<str>(n, base.clone())",
        "    for e in edits { v[e.0] = e.1.clone() }",
        '    std.text.join(v, ",")',
        "}",
        "",
        "priv fn expected_keys() -> Vec<str> {",
        "    [",
    ]
    identities = [key_source(key) for key in keys]
    coverage.extend("    " + " ".join(identities[i : i + 16]) for i in range(0, len(keys), 16))
    coverage.extend(["    ]", "}"])
    rust.append("}")
    (ROOT / "examples/blood_table.rs").write_text("\n".join(rust) + "\n")
    subprocess.run(
        [str(shutil.which("rustfmt")), "--edition", "2024", "examples/blood_table.rs"],
        cwd=ROOT,
        check=True,
    )
    (ROOT / "blood/check/coverage.blood").write_text("\n".join(coverage) + "\n")
    (ROOT / "blood/check/dispatch.blood").write_text(
        "namespace check\n\npriv fn replay_batch(c: Vec<str>) -> str fails { ReplayError } {\n"
        "    match c[0] {\n" + "\n".join(dispatch) + "\n        _ => { fail .Invalid },\n    }\n}\n"
    )


if __name__ == "__main__":
    generate()
