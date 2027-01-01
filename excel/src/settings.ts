// Settings of the workbook: one default Settings object, and the functions that change and show it.
import * as P from "../../wasm/js/index.js";
import { ExcelError, toExcelError } from "./runtime.ts";
import type { Arg, Matrix } from "./runtime.ts";

let made: P.Settings | null = null;
// Made at the first use: the module of the library must be loaded (`init`) first.
const cur = (): P.Settings => (made ??= new P.Settings());

/** The default settings. */
export const defaultSettings = (): P.Settings => cur();

const text = (name: string, v: Arg): string => {
  if (typeof v !== "string") throw new ExcelError("#VALUE!", name, "text is needed");
  return v;
};
const guard = <T>(f: () => T): T => {
  try {
    return f();
  } catch (e) {
    throw toExcelError(e);
  }
};
const hex = (s: P.Settings): string => s.fingerprint().toString(16).padStart(16, "0");

/** Sets the default again (compiled values). Gives the fingerprint. */
export const settingsReset = (): string => guard(() => hex((made = new P.Settings())));
/** Applies the text of a settings file to the default. Gives the number of lines applied. */
export const settingsFromYaml = (t: Arg): number => guard(() => cur().applyYaml(text("text", t)));
/** Applies `RICEMATH_PRESSURE_*` lines to the default. Gives the number applied. */
export const settingsFromEnv = (t: Arg): number => guard(() => cur().applyEnvText(text("text", t)));
/** Sets one setting. Gives the fingerprint. */
export const settingsSet = (key: Arg, value: Arg, stdDev?: Arg): string =>
  guard(() => {
    if (typeof value !== "number") throw new ExcelError("#VALUE!", "value", "a number is needed");
    if (stdDev !== undefined && stdDev !== null && stdDev !== "" && typeof stdDev !== "number") {
      throw new ExcelError("#VALUE!", "std_dev", "a number is needed");
    }
    cur().set(text("key", key), value, typeof stdDev === "number" ? stdDev : 0);
    return hex(cur());
  });
/** The value and the standard deviation of one setting, in one row. */
export const settingsGet = (key: Arg): Matrix =>
  guard(() => {
    const g = cur().get(text("key", key));
    return [[g.value, g.stdDev]];
  });
/** Checks the default settings (ranges and relations of the values). Gives TRUE, or an error that names the setting. */
export const settingsValidate = (): boolean =>
  guard(() => {
    cur().validate();
    return true;
  });
/** The default settings as text. */
export const settingsYaml = (): string => guard(() => cur().yaml());
/** Key, unit, citation, locator and text of each setting. */
export const settingsDescribe = (): Matrix =>
  guard(() => P.settingsInfo().map((e) => [e.key, e.unit, e.citation, e.locator, e.text]));
