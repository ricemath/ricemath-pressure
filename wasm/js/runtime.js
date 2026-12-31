// Runtime of @ricemath/pressure: memory of the caller, errors and the generic call.
// Call `load()` once before any other call; explicit module bytes are also accepted.

const KINDS = {
  1: "OutOfRange", 2: "NotFinite", 3: "BadSetting", 10: "BadStdDev", 11: "BadCorrelation",
  12: "Unavailable", 13: "LengthMismatch", 20: "UnknownKey", 21: "UnknownSet", 22: "BadNumber",
  23: "OutOfRange", 24: "NegativeStdDev", 25: "BadSyntax", 26: "TooDeep", 27: "DuplicateKey",
  28: "DuplicateSection", 29: "NotSupported", 100: "NullPointer", 101: "Internal",
  102: "BufferTooSmall", 103: "BadPointer", 104: "BadLength",
};
const ENUMS = {
  shape: { cylinder: 0, sphere: 1 },
  ends: { open: 0, closed: 1, planestrain: 2 },
  edge: { clamped: 0, freeturning: 1 },
  criterion: { tresca: 0, vonmisesclosedends: 1 },
};
const WARNINGS = { 1: "nearLimit", 2: "outsideCalibration" };
export const DETAIL = 128;

/** The error of a call: `kind` (name), `status` (code), `argument`, `reason`, and `line` for a config text. */
export class PressureError extends Error {
  constructor(status, argument = "", reason = "", line = 0, extra = {}) {
    super(`${KINDS[status] ?? "Error " + status}${argument ? " (" + argument + ")" : ""}${reason ? ": " + reason : ""}`);
    this.name = "PressureError";
    this.kind = KINDS[status] ?? "Unknown";
    this.status = status;
    this.argument = argument;
    this.reason = reason;
    this.line = line;
    Object.assign(this, extra);
  }
}

let X = null;
/** The exports of the module. */
export const wasm = () => {
  if (X === null) throw new Error("@ricemath/pressure: call init() first");
  return X;
};
/** Loads the adjacent module by default, or bytes, a `WebAssembly.Module` or a `Response`. */
export async function init(source) {
  let s = await source;
  if (s === undefined) {
    const url = new URL("./ricemath_pressure.wasm", import.meta.url);
    if (url.protocol === "file:") {
      const { readFile } = await import("node:fs/promises");
      s = await readFile(url);
    } else {
      s = await fetch(url);
      if (!s.ok) throw new Error(`@ricemath/pressure: module fetch failed (${s.status})`);
    }
  }
  let module = s;
  if (!(s instanceof WebAssembly.Module)) {
    module = await WebAssembly.compile(typeof s.arrayBuffer === "function" && !(s instanceof ArrayBuffer) && !ArrayBuffer.isView(s) ? await s.arrayBuffer() : s);
  }
  X = (await WebAssembly.instantiate(module, {})).exports;
}
export const load = init;
export const view = () => new DataView(wasm().memory.buffer);
export const bytes = () => new Uint8Array(wasm().memory.buffer);

/** Blocks of one call; `free` gives all of them back, also after an error. */
export class Arena {
  constructor() {
    this.list = [];
  }
  alloc(n) {
    const len = Math.max(n, 8);
    const p = wasm().rm_pressure_wasm_alloc(len);
    if (p === 0) throw new PressureError(101, "", "out of memory");
    this.list.push([p, len]);
    return p;
  }
  text(s) {
    const b = new TextEncoder().encode(s);
    const p = this.alloc(b.length);
    bytes().set(b, p);
    return [p, b.length];
  }
  free() {
    for (const [p, l] of this.list) wasm().rm_pressure_wasm_free(p, l);
    this.list = [];
  }
}
const cstr = (p, max) => {
  const b = bytes().subarray(p, p + max);
  const end = b.indexOf(0);
  return new TextDecoder().decode(end < 0 ? b : b.subarray(0, end));
};
/** Throws the error of a detail block when the status is not 0. */
export function check(status, det, extra) {
  if (status === 0) return;
  const v = view();
  throw new PressureError(status, cstr(det + 4, 48), cstr(det + 52, 64), v.getUint32(det + 116, true), extra);
}

const isMeasured = (v) => v !== null && typeof v === "object" && "value" in v;
const enumValue = (name, v) => {
  if (typeof v === "number") return v;
  const k = String(v).toLowerCase().replace(/[-_ ]/g, "");
  const n = ENUMS[name]?.[k];
  if (n === undefined) throw new PressureError(1, name, "unknown name " + String(v));
  return n;
};
const sd = (m) => (isMeasured(m) ? Number(m.stdDev ?? m.std_dev ?? 0) : 0);
const val = (m) => Number(isMeasured(m) ? m.value : m);
const warning = (v, o) => {
  const k = v.getInt32(o, true);
  return k === 0 ? null : { kind: WARNINGS[k] ?? "unknown", input: cstr(o + 4, 48) };
};
const field = (v, o) => {
  if (v.getInt32(o, true) !== 0) return null;
  return { value: v.getFloat64(o + 8, true), stdDev: v.getFloat64(o + 16, true), warning: warning(v, o + 24) };
};
const FIELD = 80;
const UNC = 72;
const outSize = (o, n) => (o.k === "d" ? 8 : o.k === "u" ? UNC : o.k === "F" ? FIELD * o.names.length : o.k === "s" ? o.size : 8 * n);
function decode(o, p) {
  const v = view();
  if (o.k === "d") return v.getFloat64(p, true);
  if (o.k === "u") return { value: v.getFloat64(p, true), stdDev: v.getFloat64(p + 8, true), warning: warning(v, p + 16) };
  if (o.k === "F") return Object.fromEntries(o.names.map((n, i) => [n, field(v, p + FIELD * i)]));
  return Object.fromEntries(o.f.map(([n, t, off]) => [n, t === "f" ? v.getFloat64(p + off, true) : v.getInt32(p + off, true)]));
}

function run(spec, o, get, opts) {
  const ar = new Arena();
  try {
    const det = ar.alloc(DETAIL);
    const vals = [];
    let out = 0, grad = 0, bad = 0, n = opts.n ?? 0;
    const measured = spec.a.filter((a) => !(a in ENUMS));
    for (const t of spec.t) {
      const [k, name] = t.split(":");
      if (k === "n") vals.push(val(get(name)));
      else if (k === "e") vals.push(enumValue(name, get(name)));
      else if (k === "m") {
        const p = ar.alloc(16);
        view().setFloat64(p, val(get(name)), true);
        view().setFloat64(p + 8, sd(get(name)), true);
        vals.push(p);
      } else if (k === "a") {
        const p = ar.alloc(8 * n);
        const src = get(name);
        for (let i = 0; i < n; i++) view().setFloat64(p + 8 * i, Number(src[i]), true);
        vals.push(p);
      } else if (k === "V" || k === "S") {
        const p = ar.alloc(8 * measured.length);
        measured.forEach((a, i) => view().setFloat64(p + 8 * i, k === "V" ? val(get(a)) : sd(get(a)), true));
        vals.push(p);
      } else if (k === "C") {
        const m = opts.correlation;
        const c = measured.length;
        if (!m) vals.push(0);
        else {
          const p = ar.alloc(8 * c * c);
          for (let i = 0; i < c; i++) for (let j = 0; j < c; j++) view().setFloat64(p + 8 * (i * c + j), Number(m[i]?.[j]), true);
          vals.push(p);
        }
      } else if (k === "O") vals.push((out = ar.alloc(spec.x.endsWith("_batch") ? 8 * n : outSize(o, n))));
      else if (k === "G") vals.push((grad = ar.alloc(8 * spec.g.reduce((x, y) => x * y, 1))));
      else if (k === "N") vals.push(n);
      else if (k === "B") vals.push((bad = ar.alloc(8)));
      else if (k === "D") vals.push(det);
    }
    const st = wasm()["rm_pressure_" + (opts.x ?? spec.x)](...vals);
    check(st, det, bad ? { index: view().getUint32(bad, true) } : undefined);
    if (spec.x.endsWith("_batch")) return new Float64Array(bytes().slice(out, out + 8 * n).buffer);
    const result = decode(o, out);
    if (!grad) return result;
    const g = Array.from({ length: spec.g.reduce((x, y) => x * y, 1) }, (_, i) => view().getFloat64(grad + 8 * i, true));
    const rows = spec.g.length > 1 ? Array.from({ length: spec.g[0] }, (_, r) => g.slice(r * spec.g[1], (r + 1) * spec.g[1])) : g;
    return { result, gradient: rows };
  } finally {
    ar.free();
  }
}

/** Builds the function of a spec made by tools/gen_js.py. */
export function make(spec) {
  const named = (a) => a.length === 1 && a[0] !== null && typeof a[0] === "object" && !isMeasured(a[0]);
  return (...args) => {
    const obj = named(args) ? args[0] : Object.fromEntries(spec.a.map((n, i) => [n, args[i]]));
    const camel = (n) => n.replace(/_(\w)/g, (_, c) => c.toUpperCase());
    const get = (n) => {
      const v = n in obj ? obj[n] : obj[camel(n)];
      if (v === undefined) throw new PressureError(1, n, "missing argument");
      return v;
    };
    const opts = { correlation: obj.correlation };
    if (spec.x.endsWith("_batch")) {
      const arrays = spec.t.filter((t) => t.startsWith("a:")).map((t) => get(t.slice(2)));
      opts.n = arrays[0].length;
      if (arrays.some((a) => a.length !== opts.n)) throw new PressureError(13, "", "the arrays differ in length");
    }
    if (spec.u && spec.a.some((a) => !(a in ENUMS) && isMeasured(get(a)))) {
      return run({ ...spec, t: spec.u.t, x: spec.u.x }, spec.u.o, get, opts);
    }
    return run(spec, spec.o, get, opts);
  };
}
