"""Generate Go settings replay data from the shared specifications and exact-number oracle.

Run with python3 -I tools/oracle/go_settings.py. No formula constants are authored here.
"""

import csv
from decimal import Decimal
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / "tests/data/go"


def decimal_text(text: str) -> str:
    """Expand the shortest binary64 text as Rust Display does."""
    return format(Decimal(repr(float(text))), "f").removesuffix(".0")


def main() -> None:
    """Write default constants, canonical YAML, FNV-1a and shared YAML cases."""
    DATA.mkdir(parents=True, exist_ok=True)
    with (ROOT / "spec/constants.tsv").open() as source:
        rows = list(csv.DictReader(source, delimiter="\t"))
    key = rows[0]["set"]
    yaml = f"pressure:\n  constants:  # {key}\n    set: {key}  # {key}\n"
    constants = "function\tcase\toption\tinputs\toutput\tvalue\tgradient\n"
    for row in rows:
        name = row["field"]
        value, sd = row["value"], row["sd"]
        yaml += f"    {name}: {decimal_text(value)}  # {key}\n"
        if float(sd) != 0:
            yaml += f"    {name}_sd: {decimal_text(sd)}  # {key}\n"
        constants += f"settings_get\t{name}\t{key}\t-\tconstants.{name}\t{value}\t{sd}\n"
    (DATA / "go_settings_constants.tsv").write_text(constants)
    fingerprint = 14695981039346656037
    for byte in yaml.encode():
        fingerprint = ((fingerprint ^ byte) * 1099511628211) & ((1 << 64) - 1)
    (DATA / "go_settings_fingerprint.tsv").write_text(
        "yaml\tfingerprint\n" + yaml.replace("\n", "\\n") + f"\t{fingerprint}\n"
    )
    cases = ["id\tform\ttext\texpect\tchecks"]
    cases.extend(
        line + ("-" if line.endswith("\t") else "")
        for line in (ROOT / "spec/config_cases.tsv").read_text().splitlines()
        if line and not line.startswith("#") and line.split("\t")[1] == "yaml"
    )
    (DATA / "go_settings_yaml.tsv").write_text("\n".join(cases) + "\n")


if __name__ == "__main__":
    main()
