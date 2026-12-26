// The class Settings: the block of settings is kept as bytes in JavaScript; each call copies it into
// the module, calls, copies it back and gives the memory back.
import { Arena, DETAIL, PressureError, bytes, check, view, wasm } from "./runtime.js";

const sizeOf = () => {
  const ar = new Arena();
  try {
    const slot = ar.alloc(8);
    const det = ar.alloc(DETAIL);
    check(wasm().rm_pressure_settings_size(slot), det);
    return view().getUint32(slot, true);
  } finally {
    ar.free();
  }
};
const readText = (call) => {
  const ar = new Arena();
  try {
    const det = ar.alloc(DETAIL);
    const need = ar.alloc(8);
    const st = call(ar, 0, 0, need, det);
    if (st !== 0 && st !== 102) check(st, det);
    const cap = view().getUint32(need, true);
    const buf = ar.alloc(cap);
    check(call(ar, buf, cap, need, det), det);
    return new TextDecoder().decode(bytes().slice(buf, buf + cap - 1));
  } finally {
    ar.free();
  }
};

/** Settings of the library: get, set, setNamed, fromYaml, fromEnvText, yaml and fingerprint. */
export class Settings {
  #block;
  constructor() {
    this.#block = null;
    this.#run("default", () => [], true, true);
  }
  /** Runs `rm_pressure_settings_<name>(block, ...args(ar), ..., detail)`. */
  #run(name, args, write, fresh = false, post = () => undefined) {
    const ar = new Arena();
    try {
      const size = sizeOf();
      const p = ar.alloc(size);
      if (!fresh) bytes().set(this.#block, p);
      const det = ar.alloc(DETAIL);
      const a = args(ar);
      const st = name === "default" ? wasm().rm_pressure_settings_default(p, size, det) : wasm()["rm_pressure_settings_" + name](p, ...a, det);
      check(st, det);
      const r = post(ar, a);
      if (write) this.#block = bytes().slice(p, p + size);
      return r;
    } finally {
      ar.free();
    }
  }
  /** The number and the standard deviation of a key. */
  get(key) {
    return this.#run("get", (ar) => [...ar.text(key), ar.alloc(16)], false, false, (ar, a) => ({
      value: view().getFloat64(a[2], true),
      stdDev: view().getFloat64(a[2] + 8, true),
    }));
  }
  /** Sets a number and its standard deviation (for a key `name_sd` the value is the standard deviation). */
  set(key, value, stdDev = 0) {
    this.#run("set", (ar) => [...ar.text(key), value, stdDev], true);
    return this;
  }
  /** Sets a number to the fraction num/den. */
  setFraction(key, num, den) {
    this.#run("set_fraction", (ar) => [...ar.text(key), BigInt(num), BigInt(den)], true);
    return this;
  }
  /** Selects a named set for a set field. */
  setNamed(key, setKey) {
    this.#run("set_named", (ar) => [...ar.text(key), ...ar.text(setKey)], true);
    return this;
  }
  /** Applies the text of a `.yml` file; gives the number of lines applied. */
  applyYaml(text) {
    return this.#run("apply_yaml", (ar) => [...ar.text(text), ar.alloc(8)], true, false, (ar, a) => view().getUint32(a[2], true));
  }
  /** Applies the text of a `.env` file; gives the number of lines applied. */
  applyEnvText(text) {
    return this.#run("apply_env_text", (ar) => [...ar.text(text), ar.alloc(8)], true, false, (ar, a) => view().getUint32(a[2], true));
  }
  /** Applies the entries of an object such as `process.env`; gives the number applied. */
  applyEnv(env) {
    let n = 0;
    for (const [name, value] of Object.entries(env)) {
      if (typeof value !== "string") continue;
      n += this.#run("apply_env_var", (ar) => [...ar.text(name), ...ar.text(value), ar.alloc(8)], true, false, (ar, a) => view().getInt32(a[4], true));
    }
    return n;
  }
  static fromYaml(text) {
    const s = new Settings();
    s.applyYaml(text);
    return s;
  }
  static fromEnvText(text) {
    const s = new Settings();
    s.applyEnvText(text);
    return s;
  }
  /** Checks that each value is finite and in its range. */
  validate() {
    this.#run("validate", () => [], false);
  }
  /** The settings as config text. */
  yaml() {
    const ar = new Arena();
    try {
      const size = sizeOf();
      const p = ar.alloc(size);
      bytes().set(this.#block, p);
      return readText((a, buf, cap, need, det) => wasm().rm_pressure_settings_yaml(p, buf, cap, need, det));
    } finally {
      ar.free();
    }
  }
  /** The fingerprint (FNV-1a, 64 bit, of the config text) as a BigInt. */
  fingerprint() {
    return this.#run("fingerprint", (ar) => [ar.alloc(8)], false, false, (ar, a) => view().getBigUint64(a[0], true));
  }
}

/** The table of settings: key, unit, citation, locator and text of each entry. */
export function settingsInfo() {
  const ar = new Arena();
  let count;
  try {
    const slot = ar.alloc(8);
    check(wasm().rm_pressure_settings_info_count(slot), ar.alloc(DETAIL));
    count = view().getUint32(slot, true);
  } finally {
    ar.free();
  }
  const names = ["key", "unit", "citation", "locator", "text"];
  return Array.from({ length: count }, (_, i) =>
    Object.fromEntries(names.map((n, f) => [n, readText((a, buf, cap, need, det) => wasm().rm_pressure_settings_info(i, f, buf, cap, need, det))])),
  );
}
export { PressureError };
