#!/bin/sh
# Check versions before any Java build. Optional POM argument supports the negative test.
set -eu
python3 -I - "${1:-java/pom.xml}" <<'PY'
from pathlib import Path
import sys
import tomllib
import xml.etree.ElementTree as ET
version = tomllib.loads(Path("Cargo.toml").read_text())["package"]["version"]
pom = ET.parse(sys.argv[1]).getroot()
if pom.findtext("{*}version") != version:
    sys.exit("POM/Cargo version mismatch")
print("Java POM/Cargo version: " + version)
PY
