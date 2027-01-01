"""Generate replay input sources, never expected results; stage under tools/oracle to run."""

import csv
import re
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def bits(value):
    """Encode a binary64 input."""
    return struct.pack(">d", value).hex()


def generate():
    """Derive cases from repository fixtures and Rust batch-test boundaries."""
    functions = re.findall(
        r"pub fn (\w+_batch)\(\s*(.*?)\) ->", (ROOT / "src/batch.rs").read_text(), re.DOTALL
    )
    cases = []
    with (ROOT / "tests/fixtures/exact_numbers.tsv").open() as file:
        fractions = [
            (int(r[1]), int(r[2]))
            for r in list(csv.reader(file, delimiter="\t"))[1:]
            if r[1] != "-"
        ]
    limit = 1 << 53
    fractions += [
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
    rust = [
        "//! Generated input cases by blood/oracle/replay.py; results come only from Rust.",
        '#![expect(clippy::print_stdout, clippy::indexing_slicing, reason = "generated oracle prints cases and edits fixed-size input vectors")]',
        "use ricemath_pressure::{batch::*, exact::fraction, Error};",
        'fn floats(v: &[f64]) -> String { v.iter().map(|x| format!("{:016x}", x.to_bits())).collect::<Vec<_>>().join(",") }',
        "fn error(e: Error) -> String { match e {",
        'Error::OutOfRange { argument } => format!("OutOfRange:{argument}"),',
        'Error::NotFinite { argument } => format!("NotFinite:{argument}"),',
        'Error::BadSetting { setting } => format!("BadSetting:{setting}"),',
        '_ => unreachable!("new error needs replay coverage"), } }',
        "fn result(r: Result<Option<ElementError>, BatchError>, out: &[f64]) -> String {",
        'let status = match r { Ok(None) => "None".into(),',
        'Ok(Some(e)) => format!("ElementError:{}:{}", e.index, error(e.error)),',
        'Err(BatchError::LengthMismatch { argument, expected, found }) => format!("LengthMismatch:{argument}:{expected}:{found}"),',
        '_ => unreachable!("new batch error needs replay coverage"), };',
        'format!("{}|{status}", floats(out)) }',
        "#[rustfmt::skip]",
        "fn main() {",
    ]
    for index, (num, den) in enumerate(fractions):
        key = f"fraction\t{index}\t{num}\t{den}"
        cases.append(key)
        rust.append(
            f'println!("{key}\\t{{}}", fraction({num}, {den}).map_or_else(|| "None".into(), |x| format!("{{:016x}}", x.to_bits())));'
        )
    for index in range(3):
        key = f"batch_kernel\t{index}"
        cases.append(key)
        rust.append(f'println!("{key}\\t{{}}", batch_kernel());')
    for kind, field in [
        ("OutOfRange", "argument"),
        ("NotFinite", "argument"),
        ("BadSetting", "setting"),
    ]:
        key = f"{kind}\t0\tinput"
        cases.append(key)
        rust.append(f'println!("{key}\\t{{}}", Error::{kind} {{ {field}: "input" }});')
    cases.append("LengthMismatch\t0\tr\t2\t1")
    rust.append(
        'println!("LengthMismatch\\t0\\tr\\t2\\t1\\t{}", BatchError::LengthMismatch { argument: "r", expected: 2, found: 1 });'
    )
    dispatch = []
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
    # Long arrays are built at runtime to keep the source compact around chunk boundaries.
    for name, signature in functions:
        args = re.findall(r"(\w+): &\[f64\]", signature)
        rows = []
        for fixture in ["piping", "thickness"]:
            with (ROOT / f"tests/data/{fixture}.tsv").open() as file:
                for row in csv.reader(file, delimiter="\t"):
                    if row[0] == name.removesuffix("_batch"):
                        values = [float(x) for x in row[3].split(";")]
                        if values not in rows:
                            rows.append(values)
        baseline = rows[0]
        batch_cases = [([[row[k] for row in rows] for k in range(len(args))], len(rows))]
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
        for k in range(len(args)):
            cols = [[x] * len(edges) for x in baseline]
            cols[k] = edges.copy()
            batch_cases.append((cols, len(edges)))
            for found in [0, 4, 6]:
                cols = [[x] * 5 for x in baseline]
                cols[k] = [baseline[k]] * found
                batch_cases.append((cols, 5))
        for n in [0, 1, 63, 64, 65, 200]:
            batch_cases.append(
                ([[rows[i % len(rows)][k] for i in range(n)] for k in range(len(args))], n)
            )
        bad_arg = 4 if "bending" in name else 1
        for value in [float("nan"), float("inf"), -float("inf"), -1.0 - abs(baseline[bad_arg])]:
            cols = [[x] * 200 for x in baseline]
            for index in [0, 63, 64, 65, 199]:
                cols[bad_arg][index] = value
            batch_cases.append((cols, 200))
        cols = [[x] * 130 for x in baseline]
        cols[bad_arg][70], cols[bad_arg][100] = float("inf"), float("nan")
        batch_cases.append((cols, 130))
        batch_cases += [
            ([[0.0] for _ in args], 1),
            ([[float("nan")] for _ in args], 1),
            ([[x] * 5 for x in baseline], 6),
        ]
        for index, (cols, n) in enumerate(batch_cases):
            key = f"{name}\t{index}\t" + "\t".join(",".join(map(bits, c)) for c in cols) + f"\t{n}"
            cases.append(key)

            def column(c):
                if not c:
                    return "vec![]"
                # Compact repeated columns and single changed elements.
                base = max(set(c), key=c.count)
                if len(c) > 10:
                    changes = "".join(
                        f"v[{i}] = f64::from_bits(0x{bits(x)});"
                        for i, x in enumerate(c)
                        if bits(x) != bits(base)
                    )
                    return (
                        f"{{ let mut v = vec![f64::from_bits(0x{bits(base)}); {len(c)}]; {changes} v }}"
                        if changes
                        else f"vec![f64::from_bits(0x{bits(base)}); {len(c)}]"
                    )
                return "vec![" + ",".join(f"f64::from_bits(0x{bits(x)})" for x in c) + "]"

            rust.append(
                "{ "
                + " ".join(f"let c{k} = {column(c)};" for k, c in enumerate(cols))
                + f" let mut out = vec![7.0; {n}]; let r = {name}("
                + ",".join(f"&c{k}" for k in range(len(cols)))
                + ", &mut out);"
                + f' println!("{name}\\t{index}'
                + "\\t{}" * (len(cols) + 2)
                + '", '
                + ",".join(f"floats(&c{k})" for k in range(len(cols)))
                + f", {n}, result(r, &out)); }}"
            )
        dispatch.append(
            f'        "{name}" => {{\n            if c.len() != {len(args) + 4} {{ fail .Invalid }}\n'
            + "".join(
                f"            let a{k} = decode_list(c[{k + 2}])?\n" for k in range(len(args))
            )
            + f"            let out = Vec.filled<f64>(decimal(c[{len(args) + 2}])?, 7.0)\n"
            + f"            let r = try ricemath_pressure.batch.{name}("
            + ", ".join(f"a{k}" for k in range(len(args)))
            + ", mut out.items.view_of())\n            batch_result(r, out)\n        },"
        )
    # Encode keys in chunks via run-length source construction, rather than huge literals.
    for key in cases:
        fields = key.split("\t")
        parts = []
        for field in fields:
            values = field.split(",")
            if len(values) > 10:
                base = max(set(values), key=values.count)
                changes = ", ".join(f'({i}, "{x}")' for i, x in enumerate(values) if x != base)
                parts.append(f'cells("{base}", {len(values)}, [{changes}])')
            else:
                parts.append('"' + field + '"')
        coverage.append("    std.text.join([" + ", ".join(parts) + '], "\\t"),')
    coverage += ["    ]", "}"]
    first = coverage.index("    [") + 1
    coverage = (
        coverage[:first]
        + [" ".join(coverage[i : i + 2]) for i in range(first, len(coverage) - 2, 2)]
        + coverage[-2:]
    )
    rust.append("}")
    (ROOT / "examples/blood_table.rs").write_text("\n".join(rust) + "\n")
    (ROOT / "blood/check/coverage.blood").write_text("\n".join(coverage) + "\n")
    (ROOT / "blood/check/dispatch.blood").write_text(
        "namespace check\n\npriv fn replay_batch(c: Vec<str>) -> str fails { ReplayError } {\n    match c[0] {\n"
        + "\n".join(dispatch).replace(
            "mut out.items.view_of()", "mut out.items.slice_mut(0, out.len())"
        )
        + "\n        _ => { fail .Invalid },\n    }\n}\n"
    )


if __name__ == "__main__":
    generate()
