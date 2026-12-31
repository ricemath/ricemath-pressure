"""Compile and run one language example from the uncertainty guide, offline."""

import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LIB = ROOT / "target/debug"


def run(args, cwd, env):
    """Run one build or program, keeping build chatter off the example's stdout."""
    result = subprocess.run(
        args, cwd=cwd, env=env, text=True, capture_output=True, check=False, timeout=55
    )
    if result.returncode:
        raise RuntimeError(f"{args[0]} failed:\n{result.stdout}\n{result.stderr}")
    return result.stdout


def execute(language, code, work, env):
    """Build the documented code against its repository package and return its stdout."""
    source = work / "guide"
    binary = work / "guide-bin"
    static = str(LIB / "libricemath_pressure_capi.a")
    link = [static, "-lpthread", "-ldl", "-lm"]
    command = None
    if language in ("c", "cobol", "fortran", "ada"):
        suffix = {"c": "c", "cobol": "cob", "fortran": "f90", "ada": "adb"}[language]
        source = source.with_suffix("." + suffix)
        source.write_text(code, encoding="utf-8")
        if language == "c":
            build = [
                "cc",
                "-std=c99",
                "-Wall",
                "-Wextra",
                "-Werror",
                "-I" + str(ROOT / "capi/include"),
                str(source),
                *link,
                "-o",
                str(binary),
            ]
        elif language == "cobol":
            build = [
                "cobc",
                "-x",
                "-fstatic-call",
                "-I",
                str(ROOT / "cobol/copy"),
                "-I",
                str(ROOT / "cobol/generated"),
                "-I" + str(ROOT / "capi/include"),
                str(source),
                str(ROOT / "cobol/generated/rm_cobol_u.c"),
                *link,
                "-o",
                str(binary),
            ]
        elif language == "fortran":
            build = [
                "gfortran",
                "-std=f2018",
                str(ROOT / "fortran/src/ricemath_pressure.f90"),
                str(source),
                *link,
                "-o",
                str(binary),
            ]
        else:
            build = [
                "gnatmake",
                "-q",
                "-gnat2022",
                "-I" + str(ROOT / "ada/src"),
                str(source),
                "-o",
                str(binary),
            ]
        run(build, work, env)
        command = [str(binary)]
    elif language == "go":
        (work / "go.mod").write_text(
            "module guide\ngo 1.23\nrequire github.com/ricemath/ricemath-pressure/go v0.0.0\n"
            f"replace github.com/ricemath/ricemath-pressure/go => {ROOT / 'go'}\n",
            encoding="utf-8",
        )
        source = source.with_suffix(".go")
        source.write_text(code, encoding="utf-8")
        env["GOWORK"] = "off"
        env["GOPROXY"] = "off"
        command = ["go", "run", "-mod=mod", str(source)]
    elif language == "php":
        source = source.with_suffix(".php")
        source.write_text(code, encoding="utf-8")
        return run(["php", "-d", "ffi.enable=1", str(source)], ROOT, env)
    elif language == "perl":
        source = source.with_suffix(".pl")
        source.write_text(code, encoding="utf-8")
        command = ["perl", "-I" + str(ROOT / "perl/lib"), str(source)]
    elif language in ("java", "kotlin"):
        classes = work / "classes"
        classes.mkdir()
        sources = sorted((ROOT / "java/src").rglob("*.java"))
        sources += sorted((ROOT / "java/generated").rglob("*.java"))
        run(["javac", "--release", "22", "-d", str(classes), *map(str, sources)], work, env)
        if language == "java":
            source = work / "Guide.java"
            source.write_text(code, encoding="utf-8")
            run(
                ["javac", "--release", "22", "-cp", str(classes), "-d", str(classes), str(source)],
                work,
                env,
            )
            command = ["java", "--enable-native-access=ALL-UNNAMED", "-cp", str(classes), "Guide"]
        else:
            source = work / "Guide.kt"
            source.write_text(code, encoding="utf-8")
            sources = sorted((ROOT / "kotlin/src").rglob("*.kt"))
            jar = work / "guide.jar"
            run(
                [
                    "kotlinc",
                    "-jvm-target",
                    "22",
                    "-cp",
                    str(classes),
                    "-include-runtime",
                    "-d",
                    str(jar),
                    *map(str, sources),
                    str(source),
                ],
                work,
                env,
            )
            command = [
                "java",
                "--enable-native-access=ALL-UNNAMED",
                "-cp",
                str(jar) + os.pathsep + str(classes),
                "GuideKt",
            ]
    elif language in ("csharp", "vb"):
        suffix = "cs" if language == "csharp" else "vb"
        source = work / ("Guide." + suffix)
        source.write_text(code, encoding="utf-8")
        project = work / ("Guide." + suffix + "proj")
        project.write_text(
            '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><OutputType>Exe</OutputType>'
            "<TargetFramework>net10.0</TargetFramework><UseAppHost>false</UseAppHost>"
            '</PropertyGroup><ItemGroup><ProjectReference Include="'
            + str(ROOT / "csharp/src/Ricemath.Pressure.csproj")
            + '" /></ItemGroup></Project>',
            encoding="utf-8",
        )
        (work / "NuGet.Config").write_text(
            "<configuration><packageSources><clear /></packageSources></configuration>",
            encoding="utf-8",
        )
        run(["dotnet", "build", str(project), "--nologo", "-v", "q"], work, env)
        command = ["dotnet", str(work / "bin/Debug/net10.0/Guide.dll")]
    elif language == "swift":
        module = work / "module"
        module.mkdir()
        sources = sorted((ROOT / "swift/Sources/RiceMathPressure").glob("*.swift"))
        run(
            [
                "swiftc",
                "-emit-library",
                "-emit-module",
                "-module-name",
                "RiceMathPressure",
                "-module-cache-path",
                str(work / "swift-cache"),
                "-I",
                str(ROOT / "swift/Sources/CRiceMathPressure"),
                "-L",
                str(LIB),
                "-lricemath_pressure_capi",
                *map(str, sources),
                "-o",
                str(module / "libRiceMathPressure.so"),
            ],
            module,
            env,
        )
        source = work / "main.swift"
        source.write_text(code, encoding="utf-8")
        run(
            [
                "swiftc",
                "-I",
                str(module),
                "-module-cache-path",
                str(work / "swift-cache"),
                "-I",
                str(ROOT / "swift/Sources/CRiceMathPressure"),
                "-L",
                str(module),
                "-lRiceMathPressure",
                "-L",
                str(LIB),
                "-lricemath_pressure_capi",
                str(source),
                "-o",
                str(binary),
            ],
            work,
            env,
        )
        env["LD_LIBRARY_PATH"] = str(module) + os.pathsep + str(LIB)
        command = [str(binary)]
    elif language == "js":
        source = source.with_suffix(".mjs")
        source.write_text(
            code.replace('"@ricemath/pressure"', repr((ROOT / "wasm/js/index.js").as_uri())),
            encoding="utf-8",
        )
        command = ["node", str(source)]
    elif language in ("excel", "excel-xll"):
        formulas = []
        for line in code.splitlines():
            match = re.fullmatch(r"=(?:RICEMATH\.PRESSURE\.|PRESSURE_)(\w+)\(([^)]*)\)", line)
            if not match:
                raise ValueError("bad spreadsheet formula: " + line)
            formulas.append((match[1], match[2].split(",")))
        if language == "excel-xll":
            run(
                [
                    "cc",
                    "-std=c99",
                    "-D_POSIX_C_SOURCE=200809L",
                    "-I" + str(ROOT / "capi/include"),
                    "-I" + str(ROOT / "excel-xll/src"),
                    str(ROOT / "tools/uncertainty_xll.c"),
                    str(ROOT / "excel-xll/src/rmx.c"),
                    str(ROOT / "excel-xll/src/rmx_settings.c"),
                    *link,
                    "-o",
                    str(binary),
                ],
                work,
                env,
            )
            return "".join(
                run([str(binary), "PRESSURE_" + name, *args], work, env) for name, args in formulas
            )
        source = source.with_suffix(".mjs")
        source.write_text(
            f"import {{allFunctions, init}} from {(ROOT / 'excel/src/index.ts').as_uri()!r};\n"
            'import {readFileSync} from "node:fs";\n'
            f"await init(readFileSync({str(ROOT / 'wasm/ricemath_pressure.wasm')!r}));\n"
            "const f = allFunctions();\n"
            + "".join(
                f"console.log(f[{name!r}](...{args!r}.map(Number))[0]"
                '.filter(x => typeof x === "number").map(x => x.toFixed(9)).join(" "));\n'
                for name, args in formulas
            ),
            encoding="utf-8",
        )
        command = ["node", str(source)]
    elif language == "matlab":
        source = source.with_suffix(".m")
        source.write_text(code, encoding="utf-8")
        run(
            [
                "mkoctfile",
                "--mex",
                "-I" + str(ROOT / "capi/include"),
                str(ROOT / "matlab/src/ricemath_pressure_mex.c"),
                *link,
                "-o",
                str(work / "ricemath_pressure_mex.mex"),
            ],
            work,
            env,
        )
        command = [
            "octave",
            "--no-gui",
            "--quiet",
            "--norc",
            "--eval",
            f"addpath('{ROOT / 'matlab'}'); run('{source}');",
        ]
    elif language == "r":
        package = work / "r"
        shutil.copytree(ROOT / "r", package)
        library = work / "r-lib"
        library.mkdir()
        env["RM_R_CAPI_INCLUDE"] = str(ROOT / "capi/include")
        env["RM_R_CAPI_LIB"] = static
        env["R_LIBS_USER"] = str(library)
        env.pop("RICEMATH_PRESSURE_LIB", None)
        run(
            ["R", "CMD", "INSTALL", "--no-docs", "--no-html", "-l", str(library), str(package)],
            work,
            env,
        )
        source = source.with_suffix(".R")
        source.write_text(code, encoding="utf-8")
        command = ["Rscript", "--vanilla", str(source)]
    else:
        raise ValueError("unsupported language: " + language)
    return run(command, work, env)


def main():
    """Read one snippet on stdin; only its program output goes to stdout."""
    env = {key: value for key, value in os.environ.items() if not key.startswith("RICEMATH_")}
    env["RICEMATH_PRESSURE_LIB"] = str(LIB / "libricemath_pressure_capi.so")
    env["LD_LIBRARY_PATH"] = str(LIB)
    env["LC_ALL"] = "C"
    env["DOTNET_CLI_TELEMETRY_OPTOUT"] = "1"
    with tempfile.TemporaryDirectory(prefix="pressure-uncertainty-") as folder:
        output = execute(sys.argv[1], sys.stdin.read(), Path(folder), env)
    sys.stdout.write(output)


if __name__ == "__main__":
    main()
