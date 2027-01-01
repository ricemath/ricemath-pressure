// Node tests of the Excel package: replay of the reference rows, one invalid input for each function,
// ranges, uncertain rows, settings (spec/config_cases.tsv) and the coverage of the C header.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";
import { fileURLToPath } from "node:url";
import { SPECS } from "../generated/functions.ts";
import { allFunctions, init, register } from "../src/index.ts";
import { ExcelError, makeFunction } from "../src/runtime.ts";
import type { Arg, Matrix } from "../src/runtime.ts";
import * as S from "../src/settings.ts";

const root = join(fileURLToPath(new URL(".", import.meta.url)), "..", "..");
const read = (p: string): string => readFileSync(join(root, p), "utf8");
await init(readFileSync(join(root, "wasm", "ricemath_pressure.wasm")));
const fns = allFunctions();
const fn = (id: string) => fns[id] as (...a: Arg[]) => Matrix;
const dv = new DataView(new ArrayBuffer(8));
const bits = (x: number): string => (dv.setFloat64(0, x), dv.getBigUint64(0).toString(16).padStart(16, "0"));
const headerNames = (): string[] =>
  [...read("capi/include/ricemath_pressure.h").matchAll(/^int32_t rm_pressure_(\w+)\(/gm)].map((m) => m[1] as string);

test("coverage: each plain function of the header has an Excel function, and `_u` forms have `_U`", () => {
  const names = headerNames();
  assert.ok(names.length > 0, "no function in the header");
  const plain = names.filter((n) => !/^settings_|_(u|propagate|batch)$/.test(n));
  assert.ok(plain.length > 0, "no plain function in the header");
  const meta = JSON.parse(read("excel/generated/functions.json")) as { functions: { id: string; name: string }[] };
  const ids = new Set(meta.functions.map((f) => f.id));
  for (const n of plain) {
    assert.ok(ids.has(n.toUpperCase()), "no Excel function for " + n);
    assert.ok(fns[n.toUpperCase()], "no implementation for " + n);
    const hasU = names.includes(n + "_u") || names.includes(n + "_propagate");
    assert.equal(ids.has(n.toUpperCase() + "_U"), hasU, "the _U form of " + n);
    assert.equal(Boolean(fns[n.toUpperCase() + "_U"]), hasU, "the _U implementation of " + n);
  }
  for (const f of meta.functions) assert.ok(fns[f.id], "functions.json names a function that is not implemented: " + f.id);
  assert.equal(SPECS.length, plain.length);
  const manifest = read("excel/generated/manifest.xml");
  assert.ok(manifest.includes('DefaultValue="RICEMATH.PRESSURE"'));
});

test("reference rows: same bits as the native call", () => {
  let rows = 0;
  for (const line of read("target/wasm-expected.tsv").split("\n").filter((l) => l)) {
    const [file, name, id, status, ...out] = line.split("\t") as [string, string, string, string, ...string[]];
    const data = read(`tests/data/${file}.tsv`).split("\n").slice(1).filter((l) => l);
    const row = data.map((l) => l.split("\t")).find((c) => c[0] === name && c[1] === id && c[2] === "-");
    assert.ok(row, `row ${name} ${id}`);
    const inputs = (row[3] as string).split(";").map(Number);
    const f = fn(name.toUpperCase());
    assert.ok(f, "no Excel function " + name);
    if (status !== "0") {
      assert.throws(() => f(...inputs), ExcelError, `${name} ${id}`);
      continue;
    }
    const got = f(...inputs)[0] as number[];
    got.forEach((v, i) => {
      const ok = bits(v) === out[i] || (Number.isInteger(v) && BigInt(v) === BigInt.asUintN(32, BigInt("0x" + out[i])) % 2n ** 32n);
      assert.ok(ok, `${name} ${id} output ${i}: ${v}`);
    });
    rows += 1;
  }
  assert.ok(rows > 100, "rows: " + rows);
});

test("each function: one invalid input gives #NUM! or #VALUE! with the argument name", () => {
  for (const spec of SPECS) {
    const good = spec.args.map(([, k]) => (k === "e" ? 0 : 0.5));
    const f = fn(spec.id);
    for (const bad of [NaN, "text"]) {
      const first = spec.args.findIndex(([, k]) => k === "n");
      const args: Arg[] = [...good];
      args[first] = bad as Arg;
      const name = spec.args[first]?.[0] as string;
      assert.throws(
        () => f(...args),
        (e: unknown) => e instanceof ExcelError && e.message.includes(name) && (e.code === "#NUM!" || e.code === "#VALUE!"),
        `${spec.id} ${String(bad)}`,
      );
    }
    assert.throws(() => f(), (e: unknown) => e instanceof ExcelError && e.code === "#VALUE!", spec.id + " missing");
  }
});

test("error codes: a number out of range is #NUM!, a text is #VALUE!", () => {
  const f = fn("LAME_HOOP_STRESS");
  assert.throws(() => f(1, 0, 0.1, 0.05, 0.05), (e: unknown) => e instanceof ExcelError && e.code === "#NUM!" && e.message.includes("r_o"));
  assert.throws(() => f("x", 0, 0.05, 0.1, 0.05), (e: unknown) => e instanceof ExcelError && e.code === "#VALUE!" && e.message.includes("p_i"));
  assert.throws(() => fn("THICK_CYLINDER_BORE_CHECK")(1, 0, 1, 2, 0.3, 5, "nonsense"), ExcelError);
});

test("a range gives an array; a scalar is repeated; ranges of different size are an error", () => {
  const f = fn("LAME_HOOP_STRESS");
  const r = f(50e6, 0, 0.05, 0.1, [[0.05], [0.075], [0.1]]);
  assert.equal(r.length, 3);
  assert.equal(r[0]?.[0], (f(50e6, 0, 0.05, 0.1, 0.05)[0] as number[])[0]);
  assert.equal(r[2]?.[0], (f(50e6, 0, 0.05, 0.1, 0.1)[0] as number[])[0]);
  assert.throws(() => f([[1, 2]], 0, 0.05, 0.1, [[0.05], [0.06]]), (e: unknown) => e instanceof ExcelError && e.code === "#VALUE!");
  const row = fn("THICK_SPHERE_STRESSES")(50e6, 0, 0.05, 0.1, [[0.05], [0.06]]);
  assert.equal(row.length, 2);
  assert.equal(row[0]?.length, 2);
});

test("_U gives value, std_dev and note; the correlation form is used with a matrix", () => {
  const u = fn("LAME_HOOP_STRESS_U");
  const r = u(50e6, 0, 0.05, 0.1, 0.05, 1e6, 0, 0, 0, 0);
  assert.equal(r.length, 1);
  assert.equal((r[0] as number[])[0], (fn("LAME_HOOP_STRESS")(50e6, 0, 0.05, 0.1, 0.05)[0] as number[])[0]);
  assert.ok(Math.abs((r[0]?.[1] as number) - 1.6666666666666667e6) < 1);
  assert.equal(r[0]?.[2], "");
  const sd = [1e6, 0, 1e-4, 1e-4, 0];
  const c = u(50e6, 0, 0.05, 0.1, 0.05, ...sd, [[1, 0, 0, 0, 0], [0, 1, 0, 0, 0], [0, 0, 1, 0.5, 0], [0, 0, 0.5, 1, 0], [0, 0, 0, 0, 1]]);
  const d = u(50e6, 0, 0.05, 0.1, 0.05, ...sd);
  assert.notEqual(c[0]?.[1], d[0]?.[1]);
  const fields = fn("THICK_SPHERE_STRESSES_U")(50e6, 0, 0.05, 0.1, 0.05, 1e6, 0, 0, 0, 0);
  assert.equal(fields.length, 2);
  assert.equal(fields[0]?.length, 3);
  assert.throws(() => u(50e6, 0, 0.05, 0.1, 0.05, -1, 0, 0, 0, 0), (e: unknown) => e instanceof ExcelError && e.code === "#NUM!");
});

test("settings: default, set, yaml, describe; config cases of spec/config_cases.tsv", () => {
  S.settingsReset();
  const fp = S.settingsReset();
  const g = S.settingsGet("constants.gravitational_constant");
  assert.ok((g[0]?.[0] as number) > 6e-11);
  assert.notEqual(S.settingsSet("constants.gravitational_constant", 6.7e-11, 1e-12), fp);
  assert.deepEqual(S.settingsGet("constants.gravitational_constant"), [[6.7e-11, 1e-12]]);
  assert.equal(S.settingsValidate(), true);
  assert.ok(S.settingsYaml().startsWith("pressure:"));
  assert.ok(S.settingsDescribe().length > 0);
  assert.throws(() => S.settingsGet("nope"), (e: unknown) => e instanceof ExcelError && e.code === "#VALUE!");
  assert.throws(() => S.settingsFromYaml(5), ExcelError);
  assert.equal(S.settingsReset(), fp);
  const un = (t: string): string => t.replaceAll("\\n", "\n").replaceAll("\\r", "\r").replaceAll("\\t", "\t");
  let cases = 0;
  for (const line of read("spec/config_cases.tsv").split("\n").filter((l) => l && !l.startsWith("#"))) {
    const [id, form, text, expect, checks = ""] = line.split("\t") as [string, string, string, string, string?];
    S.settingsReset();
    const w = expect.split(" ");
    const go = (): number => (form === "yaml" ? S.settingsFromYaml(un(text)) : S.settingsFromEnv(un(text)));
    if (w[0] === "ok") assert.equal(go(), Number(w[1]), id);
    else assert.throws(go, ExcelError, id);
    for (const c of checks.split(";").filter((x) => x)) {
      const [key, rest] = c.split("=") as [string, string];
      const [v, sd] = rest.split(" ") as [string, string];
      assert.deepEqual(S.settingsGet(key), [[Number(v), Number(sd)]], `${id} ${key}`);
    }
    cases += 1;
  }
  assert.ok(cases >= 41, "cases: " + cases);
  S.settingsReset();
});

test("register: an error becomes a CustomFunctions error", () => {
  const got: Record<string, (...a: Arg[]) => unknown> = {};
  class HostError extends Error {
    readonly code: string;
    constructor(code: string, message: string) {
      super(message);
      this.code = code;
    }
  }
  register({ associate: (id, f) => void (got[id] = f), Error: HostError, ErrorCode: { invalidValue: "#VALUE!", invalidNumber: "#NUM!" } });
  assert.equal(Object.keys(got).length, Object.keys(fns).length);
  assert.throws(() => (got["LAME_HOOP_STRESS"] as (...a: Arg[]) => unknown)(1, 0, 0.1, 0.05, 0.05), (e: unknown) => e instanceof HostError && e.code === "#NUM!");
  assert.ok(makeFunction);
});
