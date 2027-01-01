// Node tests of @ricemath/pressure: reference rows, uncertain results, errors, memory, settings.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { fileURLToPath } from "node:url";
import { join } from "node:path";
import * as P from "../index.js";
import { wasm } from "../runtime.js";
import { PressureError } from "../runtime.js";

const root = join(fileURLToPath(new URL(".", import.meta.url)), "..", "..", "..");
const read = (p) => readFileSync(join(root, p), "utf8");
await P.init(readFileSync(join(root, "wasm", "ricemath_pressure.wasm")));
const live = () => wasm().rm_pressure_wasm_live_blocks();
const camel = (n) => n.replace(/_(\w)/g, (_, c) => c.toUpperCase());
const dv = new DataView(new ArrayBuffer(8));
const bits = (x) => (dv.setFloat64(0, x), dv.getBigUint64(0).toString(16).padStart(16, "0"));

test("the version of package.json is the version of Cargo.toml", () => {
  const cargo = /^version = "([^"]+)"/m.exec(read("Cargo.toml"))[1];
  assert.equal(JSON.parse(read("wasm/js/package.json")).version, cargo);
});

test("reference rows: same bits as the Rust call, memory back", () => {
  let rows = 0;
  for (const line of read("target/wasm-expected.tsv").split("\n").filter((l) => l)) {
    const [file, fn, id, status, ...out] = line.split("\t");
    const data = read(`tests/data/${file}.tsv`).split("\n").slice(1).filter((l) => l);
    const row = data.map((l) => l.split("\t")).find((c) => c[0] === fn && c[1] === id && c[2] === "-");
    const inputs = row[3].split(";").map(Number);
    const f = P[camel(fn)];
    assert.ok(f, "no function " + fn);
    if (status !== "0") {
      assert.throws(() => f(...inputs), PressureError);
      continue;
    }
    const r = f(...inputs);
    const got = typeof r === "number" ? [r] : Object.values(r);
    got.forEach((v, i) => {
      const ok = bits(v) === out[i] || (Number.isInteger(v) && BigInt(v) === BigInt.asUintN(32, BigInt("0x" + out[i])) % 2n ** 32n);
      assert.ok(ok, `${fn} ${id} output ${i}: ${v}`);
    });
    rows += 1;
  }
  assert.ok(rows > 100, "rows: " + rows);
  assert.equal(live(), 0);
});

test("an uncertain argument gives an uncertain result", () => {
  const a = { p_i: 50e6, p_o: 0, r_i: 0.05, r_o: 0.1, r: 0.05 };
  const plain = P.lameHoopStress(a);
  const u = P.lameHoopStress({ ...a, p_i: { value: 50e6, stdDev: 1e6 } });
  assert.equal(u.value, plain);
  assert.ok(Math.abs(u.stdDev - 1.6666666666666667e6) < 1);
  assert.equal(u.warning, null);
  const b = P.thickCylinderBoreCheck({ ...a, nu: 0.3, sy: 400e6, ends: "closed", p_i: { value: 50e6, stdDev: 1e6 } });
  assert.ok(Math.abs(b.vonMises.stdDev - 2.309e6) < 1e4);
  assert.equal(live(), 0);
});

test("propagate gives the gradient; the batch call matches the plain call", () => {
  const g = P.lameHoopStressPropagate({ p_i: { value: 50e6, stdDev: 1e6 }, p_o: 0, r_i: 0.05, r_o: 0.1, r: 0.05 });
  assert.equal(g.gradient.length, 5);
  assert.ok(Math.abs(g.gradient[0] - 5 / 3) < 1e-9);
  const out = P.pipePressureThicknessSimpleBatch({ p: [1e6, 2e6], d_o: [0.1, 0.1], s: [100e6, 100e6] });
  assert.equal(out.length, 2);
  assert.equal(out[1], P.pipePressureThicknessSimple(2e6, 0.1, 100e6));
  assert.throws(() => P.pipePressureThicknessSimpleBatch({ p: [1], d_o: [1, 2], s: [1] }), { kind: "LengthMismatch" });
  assert.equal(live(), 0);
});

test("an error has kind, argument and reason, and the memory goes back", () => {
  let e;
  try {
    P.lameHoopStress({ p_i: 1, p_o: 0, r_i: 0.1, r_o: 0.05, r: 0.05 });
  } catch (x) {
    e = x;
  }
  assert.ok(e instanceof PressureError && e instanceof Error);
  assert.equal(e.kind, "OutOfRange");
  assert.equal(e.argument, "r_o");
  assert.ok(e.reason.length > 0);
  assert.throws(() => P.lameHoopStress({ p_i: NaN, p_o: 0, r_i: 0.05, r_o: 0.1, r: 0.05 }), { kind: "OutOfRange", argument: "p_i" });
  assert.throws(() => P.lameHoopStress({ p_i: 1 }), { kind: "OutOfRange", argument: "p_o" });
  assert.throws(() => P.thickCylinderBoreCheck({ p_i: 1, p_o: 0, r_i: 1, r_o: 2, nu: 0.3, sy: 5, ends: "nonsense" }), PressureError);
  assert.equal(live(), 0);
});

test("Settings: get, set, setFraction, setNamed, validate, yaml, fingerprint", () => {
  const s = new P.Settings();
  const fp = s.fingerprint();
  const nativeFingerprint = read("tests/data/plain_api.tsv").split("\n")
    .find((line) => line.startsWith("Settings::DEFAULT.fingerprint()\t")).split("\t")[1];
  assert.equal(fp, BigInt(nativeFingerprint));
  const g = s.get("constants.gravitational_constant");
  assert.ok(g.value > 6e-11 && g.value < 7e-11);
  s.set("constants.gravitational_constant", 6.7e-11, 1e-12);
  assert.deepEqual(s.get("constants.gravitational_constant"), { value: 6.7e-11, stdDev: 1e-12 });
  assert.notEqual(s.fingerprint(), fp);
  assert.equal(new P.Settings().fingerprint(), fp);
  assert.ok(s.yaml().startsWith("pressure:"));
  assert.throws(() => s.get("nope"), { kind: "UnknownKey" });
  assert.throws(() => s.setNamed("constants", "nope"), { kind: "UnknownSet" });
  s.setNamed("constants", "codata2022");
  s.validate();
  // Replay the generated exact-number oracle through the settings fraction method.
  for (const line of read("tests/fixtures/exact_numbers.tsv").trim().split("\n").slice(1)) {
    const [id, numerator, denominator, expectedBits] = line.split("\t");
    if (numerator === "-") continue;
    const before = s.fingerprint();
    if (BigInt(numerator) <= 0n) {
      assert.throws(() => s.setFraction("constants.speed_of_light", BigInt(numerator), BigInt(denominator)),
        { kind: "OutOfRange" }, id);
      assert.equal(s.fingerprint(), before, id);
      continue;
    }
    assert.equal(s.setFraction("constants.speed_of_light", BigInt(numerator), BigInt(denominator)), s);
    const got = s.get("constants.speed_of_light");
    assert.equal(bits(got.value), expectedBits, id);
    assert.equal(got.stdDev, 0, id);
    s.validate();
    const changed = s.fingerprint();
    assert.throws(() => s.setFraction("constants.speed_of_light", BigInt(numerator), 0n), { kind: "BadNumber" });
    assert.equal(s.fingerprint(), changed, id);
    assert.equal(P.Settings.fromYaml(s.yaml()).fingerprint(), changed, id);
  }
  assert.ok(P.settingsInfo().length > 0);
  assert.equal(live(), 0);
});

test("Settings: the config cases of spec/config_cases.tsv", () => {
  const un = (t) => t.replaceAll("\\n", "\n").replaceAll("\\r", "\r").replaceAll("\\t", "\t");
  let cases = 0;
  for (const line of read("spec/config_cases.tsv").split("\n").filter((l) => l && !l.startsWith("#"))) {
    const [id, form, text, expect, checks = ""] = line.split("\t");
    const s = new P.Settings();
    const w = expect.split(" ");
    const go = () => (form === "yaml" ? s.applyYaml(un(text)) : s.applyEnvText(un(text)));
    if (w[0] === "ok") assert.equal(go(), Number(w[1]), id);
    else assert.throws(go, (e) => e.kind === w[1] && String(e.line) === w[2], id);
    for (const c of checks.split(";").filter((x) => x)) {
      const [key, rest] = c.split("=");
      const [v, sd] = rest.split(" ");
      assert.deepEqual(s.get(key), { value: Number(v), stdDev: Number(sd) }, `${id} ${key}`);
    }
    cases += 1;
  }
  assert.ok(cases >= 41);
  assert.equal(live(), 0);
});

test("fromYaml, fromEnvText and applyEnv: no file and no environment is read", () => {
  const y = new P.Settings().yaml();
  assert.equal(P.Settings.fromYaml(y).fingerprint(), new P.Settings().fingerprint());
  assert.equal(P.Settings.fromEnvText("").fingerprint(), new P.Settings().fingerprint());
  assert.equal(new P.Settings().applyEnv({ PATH: "/bin" }), 0);
  assert.equal(live(), 0);
});
