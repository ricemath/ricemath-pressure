// Replays tests/data/*.tsv and spec/config_cases.tsv through wasm/ricemath_pressure.wasm.
// Usage: node wasm/node/replay.mjs   (run `sh wasm/build.sh` and `cargo test -p ricemath-pressure-wasm` first)
// The expected bits are those of the native Rust call (target/wasm-expected.tsv, written by
// wasm/tests/host.rs). The config cases give the expected status, line and values.
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..", "..");
const read = (p) => readFileSync(join(root, p), "utf8");
const { instance } = await WebAssembly.instantiate(readFileSync(join(root, "wasm/ricemath_pressure.wasm")), {});
const x = instance.exports;
let failures = 0;
const fail = (m) => {
  failures += 1;
  console.error("FAIL " + m);
};
const mem = () => new DataView(x.memory.buffer);
const bytes = () => new Uint8Array(x.memory.buffer);
const alloc = (n) => {
  const p = x.rm_pressure_wasm_alloc(n);
  if (p === 0) throw new Error("alloc " + n);
  return p;
};

// 1. Memory of the caller: a wrong length is an error and not a trap.
{
  const p = alloc(64);
  if (x.rm_pressure_wasm_free(p, 65) !== 104) fail("free with a wrong length");
  if (x.rm_pressure_wasm_free(p, 64) !== 0) fail("free");
  if (x.rm_pressure_wasm_free(p, 64) !== 103) fail("second free");
  if (x.rm_pressure_wasm_alloc(0) !== 0) fail("alloc 0");
  if (x.rm_pressure_wasm_alloc(0x7fffffff) !== 0) fail("alloc too large");
  if (x.rm_pressure_wasm_live_blocks() !== 0) fail("live blocks after the first test");
}

// 2. Reference rows: status and bits of the Rust call.
const NOUT = 12;
let rows = 0;
for (const line of read("target/wasm-expected.tsv").split("\n").filter((l) => l)) {
  const [file, fn, id, status, ...bits] = line.split("\t");
  const data = read(`tests/data/${file}.tsv`).split("\n").slice(1).filter((l) => l);
  const row = data.map((l) => l.split("\t")).find((c) => c[0] === fn && c[1] === id && c[2] === "-");
  const inputs = row[3].split(";").map(Number);
  const buf = alloc(8 * (inputs.length + NOUT));
  const out = buf + 8 * inputs.length;
  inputs.forEach((v, i) => mem().setFloat64(buf + 8 * i, v, true));
  const f = x["rm_pressure_" + fn];
  if (!f) {
    fail("no export " + fn);
    continue;
  }
  const st = f(...inputs, out, 0);
  if (String(st) !== status) fail(`${fn} ${id}: status ${st}, expected ${status}`);
  bits.forEach((b, i) => {
    const got = mem().getBigUint64(out + 8 * i, true).toString(16).padStart(16, "0");
    if (got !== b) fail(`${fn} ${id} output ${i}: ${got}, expected ${b}`);
  });
  x.rm_pressure_wasm_free(buf, 8 * (inputs.length + NOUT));
  rows += 1;
}

// 3. Config cases of spec/config_cases.tsv.
const KIND = { UnknownKey: 20, UnknownSet: 21, BadNumber: 22, OutOfRange: 23, NegativeStdDev: 24,
  BadSyntax: 25, TooDeep: 26, DuplicateKey: 27, DuplicateSection: 28, NotSupported: 29 };
const unescape = (s) => s.replaceAll("\\n", "\n").replaceAll("\\r", "\r").replaceAll("\\t", "\t");
const sizeSlot = alloc(8);
x.rm_pressure_settings_size(sizeSlot);
const size = mem().getUint32(sizeSlot, true);
const DETAIL = 128;
const detail = alloc(DETAIL);
const applied = alloc(8);
const result = alloc(16);
let cases = 0;
for (const line of read("spec/config_cases.tsv").split("\n").filter((l) => l && !l.startsWith("#"))) {
  const [id, form, rawText, expect, checks = ""] = line.split("\t");
  const text = new TextEncoder().encode(unescape(rawText));
  const settings = alloc(size);
  if (x.rm_pressure_settings_default(settings, size, 0) !== 0) fail(id + ": default");
  const tp = alloc(Math.max(text.length, 1));
  bytes().set(text, tp);
  mem().setUint32(applied, 0, true);
  const apply = form === "yaml" ? x.rm_pressure_settings_apply_yaml : x.rm_pressure_settings_apply_env_text;
  const st = apply(settings, tp, text.length, applied, detail);
  const w = expect.split(" ");
  if (w[0] === "ok") {
    if (st !== 0 || String(mem().getUint32(applied, true)) !== w[1]) fail(`${id}: status ${st}, expected ${expect}`);
  } else if (st !== KIND[w[1]] || String(mem().getUint32(detail + 116, true)) !== w[2]) {
    fail(`${id}: status ${st} line ${mem().getUint32(detail + 116, true)}, expected ${expect}`);
  }
  for (const check of checks.split(";").filter((c) => c)) {
    const [key, rest] = check.split("=");
    const [v, sd] = rest.split(" ");
    const kb = new TextEncoder().encode(key);
    const kp = alloc(kb.length);
    bytes().set(kb, kp);
    const g = x.rm_pressure_settings_get(settings, kp, kb.length, result, 0);
    if (g !== 0 || mem().getFloat64(result, true) !== Number(v) || mem().getFloat64(result + 8, true) !== Number(sd)) {
      fail(`${id} ${key}: status ${g}, expected ${v} ${sd}`);
    }
    x.rm_pressure_wasm_free(kp, kb.length);
  }
  x.rm_pressure_wasm_free(tp, Math.max(text.length, 1));
  x.rm_pressure_wasm_free(settings, size);
  cases += 1;
}
for (const [p, n] of [[sizeSlot, 8], [detail, DETAIL], [applied, 8], [result, 16]]) x.rm_pressure_wasm_free(p, n);
if (x.rm_pressure_wasm_live_blocks() !== 0) fail("blocks left: " + x.rm_pressure_wasm_live_blocks());

console.log(`replay: ${rows} reference rows, ${cases} config cases, ${failures} failures`);
process.exit(failures === 0 && rows > 100 && cases >= 41 ? 0 : 1);
