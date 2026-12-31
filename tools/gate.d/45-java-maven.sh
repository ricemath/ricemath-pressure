#!/bin/sh
# Offline jar assembly and replay. Can also run directly from the checkout root.
set -eu
printf '\n== Java: bundled jar, replay, loader and POM version\n'
sh tools/check_java_version.sh
nice -n 10 cargo build --offline --locked -j 2 -p ricemath-pressure-capi
JAVA_JAR_WORK=$(mktemp -d)
# Temporary build output stays outside source folders.
export JAVA_JAR_WORK
python3 -I - <<'PY'
import os
from pathlib import Path
import platform
import shutil
root = Path(os.environ['JAVA_JAR_WORK'])
system = {'Linux': 'linux', 'Darwin': 'macos', 'Windows': 'windows'}[platform.system()]
machine = platform.machine().lower()
arch = {'amd64': 'x86_64', 'arm64': 'aarch64'}.get(machine, machine)
name = {'linux': 'libricemath_pressure_capi.so', 'macos': 'libricemath_pressure_capi.dylib',
        'windows': 'ricemath_pressure_capi.dll'}[system]
native = root / 'classes' / 'native' / f'{system}-{arch}'
native.mkdir(parents=True)
shutil.copyfile(Path('target/debug') / name, native / name)
meta = root / 'classes' / 'META-INF'
meta.mkdir()
for license_file in ('LICENSE-MIT', 'LICENSE-APACHE', 'NOTICE'):
    shutil.copyfile(license_file, meta / license_file)
PY
JAVA_JAR_SOURCES=$(find java/src java/generated -name '*.java')
# shellcheck disable=SC2086
javac --release 22 -Xlint:all -Werror -d "$JAVA_JAR_WORK/classes" $JAVA_JAR_SOURCES
jar --create --file "$JAVA_JAR_WORK/pressure.jar" -C "$JAVA_JAR_WORK/classes" .
mkdir -p "$JAVA_JAR_WORK/tests" "$JAVA_JAR_WORK/tmp"
javac --release 22 -Xlint:all -Werror -cp "$JAVA_JAR_WORK/pressure.jar" -d "$JAVA_JAR_WORK/tests" \
    java/test/com/ricemath/pressure/Check.java java/test/com/ricemath/pressure/ReplayTest.java \
    java/test/com/ricemath/pressure/NativeLoaderTest.java
JAVA_JAR_CP="$JAVA_JAR_WORK/pressure.jar:$JAVA_JAR_WORK/tests"
clean_java() {
    env -u RICEMATH_PRESSURE_LIB -u LD_LIBRARY_PATH -u DYLD_LIBRARY_PATH \
        -u JAVA_TOOL_OPTIONS -u JDK_JAVA_OPTIONS -u _JAVA_OPTIONS \
        java --enable-native-access=ALL-UNNAMED "-Djava.io.tmpdir=$JAVA_JAR_WORK/tmp" \
        -cp "$JAVA_JAR_CP" "$@"
}
# Replay from a directory with no target tree: only jar classes and oracle TSV inputs are used.
JAVA_REPLAY_DATA="$PWD/tests/data"
(cd "$JAVA_JAR_WORK"; clean_java com.ricemath.pressure.ReplayTest "$JAVA_REPLAY_DATA")
clean_java com.ricemath.pressure.NativeLoaderTest extracted
clean_java -Dos.name=Plan9 -Dos.arch=riscv64 com.ricemath.pressure.NativeLoaderTest missing plan9-riscv64
# Windows aarch64 is recognized, but deliberately not in the five-platform bundle.
clean_java -Dos.name=Windows -Dos.arch=aarch64 com.ricemath.pressure.NativeLoaderTest missing windows-aarch64
jar --create --file "$JAVA_JAR_WORK/no-native.jar" -C "$JAVA_JAR_WORK/classes" com
JAVA_HOST_PLATFORM=$(python3 -I -c 'import os, pathlib; print(next((pathlib.Path(os.environ["JAVA_JAR_WORK"]) / "classes/native").iterdir()).name)')
JAVA_FULL_CP="$JAVA_JAR_CP"
JAVA_JAR_CP="$JAVA_JAR_WORK/no-native.jar:$JAVA_JAR_WORK/tests"
clean_java com.ricemath.pressure.NativeLoaderTest missing "$JAVA_HOST_PLATFORM"
JAVA_JAR_CP="$JAVA_FULL_CP"
JAVA_EXPLICIT_LIB=$(python3 -I -c 'import os, pathlib; print(next((pathlib.Path(os.environ["JAVA_JAR_WORK"]) / "classes/native").glob("*/*")).resolve())')
env RICEMATH_PRESSURE_LIB=missing-library java --enable-native-access=ALL-UNNAMED \
    "-Dricemath.pressure.lib=$JAVA_EXPLICIT_LIB" -cp "$JAVA_JAR_CP" com.ricemath.pressure.NativeLoaderTest
env RICEMATH_PRESSURE_LIB="$JAVA_EXPLICIT_LIB" java --enable-native-access=ALL-UNNAMED \
    -cp "$JAVA_JAR_CP" com.ricemath.pressure.NativeLoaderTest
env RICEMATH_PRESSURE_LIB="$JAVA_EXPLICIT_LIB" java --enable-native-access=ALL-UNNAMED \
    -Dricemath.pressure.lib=missing-library -cp "$JAVA_JAR_CP" \
    com.ricemath.pressure.NativeLoaderTest override-failure missing-library
python3 -I - <<'PY'
import os
from pathlib import Path
if list((Path(os.environ['JAVA_JAR_WORK']) / 'tmp').iterdir()):
    raise SystemExit('Java native extraction was not cleaned at shutdown')
print('Java jar replay, override precedence, platform diagnostics and cleanup: passed')
PY
