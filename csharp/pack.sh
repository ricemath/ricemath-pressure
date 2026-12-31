#!/usr/bin/env bash
# Pack and check RiceMath.Pressure, then replay this repository's fixtures through the package.
# Usage: csharp/pack.sh [native-dir], containing <rid>/native/<library file>.
# Without an argument, use this platform's library from target/release.
set -euo pipefail
cd "$(dirname "$0")/.."
out="$PWD/target/csharp"
command -v dotnet >/dev/null 2>&1 || { echo "csharp/pack.sh: required tool dotnet is not installed" >&2; exit 1; }
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1
unset RICEMATH_PRESSURE_LIB LD_LIBRARY_PATH DYLD_LIBRARY_PATH

version=$(sed -n 's/^version = "\([^"]*\)"/\1/p' Cargo.toml | head -n 1)
[ -n "$version" ] || { echo "csharp/pack.sh: no version in Cargo.toml" >&2; exit 1; }
proj_version=$(sed -n 's|.*<Version>\(.*\)</Version>.*|\1|p' csharp/src/Ricemath.Pressure.csproj)
[ "$proj_version" = "$version" ] || { echo "csharp/pack.sh: csproj version $proj_version differs from Cargo.toml $version" >&2; exit 1; }

native="${1:-}"
if [ -z "$native" ]; then
  case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) rid=linux-x64; file=libricemath_pressure_capi.so ;;
    Linux-aarch64|Linux-arm64) rid=linux-arm64; file=libricemath_pressure_capi.so ;;
    Darwin-x86_64) rid=osx-x64; file=libricemath_pressure_capi.dylib ;;
    Darwin-arm64) rid=osx-arm64; file=libricemath_pressure_capi.dylib ;;
    MINGW*-x86_64|MSYS*-x86_64) rid=win-x64; file=ricemath_pressure_capi.dll ;;
    *) echo "csharp/pack.sh: unknown platform $(uname -s)-$(uname -m)" >&2; exit 1 ;;
  esac
  [ -f "target/release/$file" ] || { echo "csharp/pack.sh: build the C library first (target/release/$file)" >&2; exit 1; }
  native="$out/native"
  python3 -I - "$native" <<'PY'
import shutil
import sys
from pathlib import Path
path = Path(sys.argv[1])
if path.exists():
    shutil.rmtree(path)
PY
  mkdir -p "$native/$rid/native"
  cp "target/release/$file" "$native/$rid/native/"
fi
native="$(cd "$native" && pwd)"
# Check the inputs before packing; an empty or misspelled native tree must fail.
python3 -I - "$native" "$out" <<'PY'
import shutil
import sys
from pathlib import Path
native, out = map(Path, sys.argv[1:])
files = {
    "linux-x64": "libricemath_pressure_capi.so",
    "linux-arm64": "libricemath_pressure_capi.so",
    "osx-x64": "libricemath_pressure_capi.dylib",
    "osx-arm64": "libricemath_pressure_capi.dylib",
    "win-x64": "ricemath_pressure_capi.dll",
}
if not any(native.iterdir()):
    sys.exit("csharp/pack.sh: no native platforms supplied")
for directory in native.iterdir():
    if directory.name not in files:
        sys.exit("csharp/pack.sh: unknown runtime identifier: " + directory.name)
    expected = directory / "native" / files[directory.name]
    if not expected.is_file() or expected.stat().st_size == 0:
        sys.exit("csharp/pack.sh: missing or empty native library: " + str(expected))
    if list(directory.iterdir()) != [expected.parent] or list(expected.parent.iterdir()) != [expected]:
        sys.exit("csharp/pack.sh: expected one native library per platform")
for name in ("pkg", "pkgtest", "pkgcache"):
    path = out / name
    if path.exists():
        shutil.rmtree(path)
(out / "pkg").mkdir(parents=True)
(out / "pkgtest").mkdir()
PY

dotnet pack csharp/src/Ricemath.Pressure.csproj -c Release -p:NativeDir="$native/" -p:PackageOutputPath="$out/pkg" -warnaserror
nupkg="$out/pkg/RiceMath.Pressure.$version.nupkg"
[ -f "$nupkg" ] || { echo "csharp/pack.sh: $nupkg was not made" >&2; exit 1; }

python3 -I - "$nupkg" "$version" "$native" <<'PY'
import sys
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path
nupkg, version, native = sys.argv[1:]
ns = {"n": "http://schemas.microsoft.com/packaging/2013/05/nuspec.xsd"}
def need(condition, message):
    if not condition:
        sys.exit("csharp/pack.sh: package check failed: " + message)
with zipfile.ZipFile(nupkg) as package:
    names = package.namelist()
    root = ET.fromstring(package.read(next(n for n in names if n.endswith(".nuspec"))))
    metadata = root.find("n:metadata", ns)
    def field(name):
        return metadata.findtext("n:" + name, namespaces=ns)
    need(field("id") == "RiceMath.Pressure", "id")
    need(field("version") == version, "version equals Cargo.toml")
    need(field("authors") == "Kevin J. Rice", "authors")
    need(bool(field("description")) and bool(field("tags")), "description and tags")
    need(field("license") == "MIT OR Apache-2.0", "licence expression")
    need(metadata.find("n:license", ns).get("type") == "expression", "licence type")
    need(metadata.find("n:repository", ns).get("url") == "https://github.com/ricemath/ricemath-pressure", "repository url")
    need(field("projectUrl").rstrip("/") == "https://ricemath.com", "project url")
    need(field("readme") == "README.md" and "README.md" in names, "readme")
    need(package.read("README.md") == Path("csharp/README.md").read_bytes(), "readme contents")
    need(not metadata.findall(".//n:dependency", ns), "no package dependency")
    need("lib/net10.0/Ricemath.Pressure.dll" in names, "assembly name")
    xml = "lib/net10.0/Ricemath.Pressure.xml"
    need(xml in names and bool(ET.fromstring(package.read(xml)).findall("members/member")), "XML documentation")
    expected = {"runtimes/" + p.relative_to(native).as_posix(): p
                for p in Path(native).glob("*/native/*")}
    need({n for n in names if n.startswith("runtimes/")} == set(expected), "native files")
    for name, path in expected.items():
        need(package.read(name) == path.read_bytes(), "native contents: " + name)
print("NuGet package: metadata, readme, native files and version " + version + " agree")
PY

# This replay reads tests/data/*.tsv and spec/config_cases.tsv directly.
cp csharp/tests/*.cs csharp/examples/Example.cs "$out/pkgtest/"
cat > "$out/pkgtest/NuGet.config" <<XML
<configuration>
  <packageSources>
    <clear />
    <add key="package-under-test" value="$out/pkg" />
  </packageSources>
  <fallbackPackageFolders><clear /></fallbackPackageFolders>
</configuration>
XML
cat > "$out/pkgtest/PackageReplay.csproj" <<XML
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <OutputType>Exe</OutputType>
    <AssemblyName>Ricemath.Pressure.PackageTests</AssemblyName>
    <RootNamespace>Ricemath.Pressure.Tests</RootNamespace>
    <TargetFramework>net10.0</TargetFramework>
    <Nullable>enable</Nullable>
    <ImplicitUsings>enable</ImplicitUsings>
    <LangVersion>latest</LangVersion>
    <AllowUnsafeBlocks>true</AllowUnsafeBlocks>
    <UseAppHost>false</UseAppHost>
    <TreatWarningsAsErrors>true</TreatWarningsAsErrors>
    <RestorePackagesPath>$out/pkgcache</RestorePackagesPath>
    <NuGetAudit>false</NuGetAudit>
  </PropertyGroup>
  <ItemGroup>
    <PackageReference Include="RiceMath.Pressure" Version="$version" />
  </ItemGroup>
</Project>
XML
dotnet restore "$out/pkgtest" --configfile "$out/pkgtest/NuGet.config" --source "$out/pkg"
dotnet build "$out/pkgtest" --no-restore -o "$out/pkgtest/out"
dotnet "$out/pkgtest/out/Ricemath.Pressure.PackageTests.dll"
