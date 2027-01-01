// Registers the functions of the namespace RICEMATH.PRESSURE (the namespace is in the manifest).
import { SPECS } from "../generated/functions.ts";
import { ExcelError, makeFunction } from "./runtime.ts";
import type { Arg } from "./runtime.ts";
import * as S from "./settings.ts";

export { init } from "../../wasm/js/index.js";

type Impl = (...args: Arg[]) => unknown;

/** All functions by id (the ids of generated/functions.json). */
export function allFunctions(): Record<string, Impl> {
  const fns: Record<string, Impl> = {};
  for (const spec of SPECS) {
    fns[spec.id] = makeFunction(spec, false);
    if (spec.uncertain) fns[spec.id + "_U"] = makeFunction(spec, true);
  }
  fns["SETTINGS_RESET"] = S.settingsReset;
  fns["SETTINGS_FROM_YAML"] = S.settingsFromYaml;
  fns["SETTINGS_FROM_ENV"] = S.settingsFromEnv;
  fns["SETTINGS_SET"] = S.settingsSet;
  fns["SETTINGS_GET"] = S.settingsGet;
  fns["SETTINGS_VALIDATE"] = S.settingsValidate;
  fns["SETTINGS_YAML"] = S.settingsYaml;
  fns["SETTINGS_DESCRIBE"] = S.settingsDescribe;
  return fns;
}

interface Host {
  associate(id: string, fn: Impl): void;
  Error: new (code: string, message: string) => Error;
  ErrorCode: { invalidValue: string; invalidNumber: string };
}

/** Gives each function to Excel (`CustomFunctions` of Office.js). An error becomes `#VALUE!` or `#NUM!`. */
export function register(host: Host): void {
  for (const [id, fn] of Object.entries(allFunctions())) {
    host.associate(id, (...args) => {
      try {
        return fn(...args);
      } catch (e) {
        if (e instanceof ExcelError) {
          throw new host.Error(e.code === "#NUM!" ? host.ErrorCode.invalidNumber : host.ErrorCode.invalidValue, e.message);
        }
        throw e;
      }
    });
  }
}

declare const CustomFunctions: Host | undefined;
// In Excel the global `CustomFunctions` exists; under Node it does not.
if (typeof CustomFunctions !== "undefined") register(CustomFunctions);
