<!-- user-page -->
# @ricemath/pressure

**Languages:** [Rust](https://github.com/ricemath/ricemath-pressure/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-pressure/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-pressure/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-pressure/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-pressure/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-pressure/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-pressure/blob/main/perl/README.md) | [Java](https://github.com/ricemath/ricemath-pressure/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-pressure/blob/main/ada/README.md) | [Kotlin](https://github.com/ricemath/ricemath-pressure/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-pressure/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-pressure/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-pressure/blob/main/matlab/README.md) | [C# and .NET](https://github.com/ricemath/ricemath-pressure/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-pressure/blob/main/excel/README.md) | [PHP](https://github.com/ricemath/ricemath-pressure/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-pressure/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-pressure/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-pressure/blob/main/blood/README.md)

Formulas for pressure vessels, thick cylinders and process piping, for web pages and Node. You give
plain numbers and get plain numbers. A value with a standard deviation gives a result with a standard
deviation. Units are SI (Pa, m); angles are in radians. This is a calculation aid, not a code check.

```sh
npm install @ricemath/pressure
```

## Use

Call `load()` once. It loads the packaged `.wasm` file next to the JavaScript wrapper,
using a file read in Node or a fetch in a browser. You can also pass module bytes.
Then each function takes an object with the Rust argument names (or plain arguments).

```js
import { load, lameHoopStress, thickCylinderBoreCheck, Settings, PressureError } from "@ricemath/pressure";

await load();

// A number gives a number: hoop stress at the bore in Pa.
console.log(lameHoopStress({ p_i: 50e6, p_o: 0, r_i: 0.05, r_o: 0.1, r: 0.05 }));

// An argument {value, stdDev} gives an uncertain result.
const u = lameHoopStress({ p_i: { value: 50e6, stdDev: 1e6 }, p_o: 0, r_i: 0.05, r_o: 0.1, r: 0.05 });
console.log(u.value, u.stdDev);

// A function with several outputs gives an object; the end condition may be a name.
const bore = thickCylinderBoreCheck({ p_i: 50e6, p_o: 0, r_i: 0.05, r_o: 0.1, nu: 0.3, sy: 400e6, ends: "closed" });
console.log(bore.vonMises, bore.safetyFactor);

// An error is a PressureError with kind, argument and reason.
try {
  lameHoopStress({ p_i: 1, p_o: 0, r_i: 0.1, r_o: 0.05, r: 0.05 });
} catch (e) {
  if (e instanceof PressureError) console.log(e.kind, e.argument);
}

// Settings: get, set, setNamed, fromYaml, fromEnvText, yaml and fingerprint.
const s = new Settings().set("constants.speed_of_light", 3e8);
console.log(s.get("constants.speed_of_light").value, s.fingerprint() !== new Settings().fingerprint());
```

Output of this example:

```text
83333333.33333333
83333333.33333333 1666666.6666666667
115470053.83792515 3.464101615137755
OutOfRange r_o
300000000 true
```

## Function names

`lameHoopStress` is the camelCase of `lame_hoop_stress`. For each Rust function:

| Name | Gives |
|---|---|
| `name(args)` | the plain call; an argument `{value, stdDev}` gives `{value, stdDev, warning}` |
| `namePropagate(args)` | `{result, gradient}`; `args.correlation` is an optional matrix |
| `nameBatch({...arrays})` | a `Float64Array`; an error has `index` of the first bad row |

Enums are numbers or names: `shape` (`"cylinder"`, `"sphere"`), `ends` (`"open"`, `"closed"`,
`"planeStrain"`), `edge` (`"clamped"`, `"freeTurning"`), `criterion` (`"tresca"`, `"vonMisesClosedEnds"`).
The call gives the memory back after each call, also after an error.

## Settings from a file or the environment (Node)

```js
import { readFileSync } from "node:fs";

const fromFile = Settings.fromYaml(readFileSync("pressure.yml", "utf8"));
const fromEnv = new Settings().applyEnv(process.env);
```

`Settings.fromEnvText(text)` reads the text of a `.env` file. `settings.yaml()` writes the settings back as text.
`settings.setFraction(key, num, den)` sets an exact fraction; the integer arguments can be `bigint`.
`settings.validate()` checks all values and throws `PressureError` for an invalid setting.
See [the settings method table](../README.md) for the C API names of these methods.

The same library is also available for MATLAB and GNU Octave (`matlab/README.md`).
## Licence

MIT OR Apache-2.0.

The same library is available for Python in `python/`, for Fortran in `fortran/` (see `fortran/README.md`), for Java (`java/README.md`) and for Perl in `perl/` (see `perl/README.md`).

Excel: the folder `excel/` uses this package for the custom functions of the namespace `RICEMATH.PRESSURE`; see `excel/README.md`.

The same library is also available for Ada (`ada/README.md`), Python (`python/README.md`), C# (`csharp/README.md`), COBOL (`cobol/README.md`) and Perl (`perl/README.md`).

## Excel add-in

The same functions are in Excel as the add-in `excel-xll/` (names `PRESSURE_<FUNCTION>`, with the ending `_U` for an uncertain number); see `excel-xll/README.md`.

## Release notes

- 0.1.0: first version. All functions of the C library, the uncertain forms and the settings, with TypeScript types. No release on npm yet.

## Technical notes

### Tests

The gate compares the output of the example.

See [numbers with an uncertainty](https://github.com/ricemath/ricemath-pressure/blob/main/docs/guide/numbers-with-an-uncertainty.md) for adjacent plain and uncertain wall calculations.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-pressure/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
