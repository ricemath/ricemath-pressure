// Core of the Excel functions: ranges, errors, plain and uncertain calls over the package of wasm/js/.
import * as P from "../../wasm/js/index.js";
import type { Spec } from "../generated/functions.ts";

export type Cell = number | string | boolean | null | undefined;
export type Arg = Cell | Cell[][];
export type Matrix = (number | string)[][];
type Json = Record<string, unknown>;
type Fn = (args: Json) => unknown;
const pkg = P as unknown as Record<string, Fn>;

/** An error for Excel: `#VALUE!` (bad argument) or `#NUM!` (number out of range). */
export class ExcelError extends Error {
  readonly code: "#VALUE!" | "#NUM!";
  readonly argument: string;
  constructor(code: "#VALUE!" | "#NUM!", argument: string, reason: string) {
    super(`${argument ? argument + ": " : ""}${reason}`);
    this.name = "ExcelError";
    this.code = code;
    this.argument = argument;
  }
}

const NUM_KINDS = new Set(["OutOfRange", "NotFinite", "BadSetting", "BadStdDev", "NegativeStdDev", "BadCorrelation", "Unavailable"]);

/** Turns any error into an `ExcelError` with the name of the argument in the message. */
export function toExcelError(e: unknown): ExcelError {
  if (e instanceof ExcelError) return e;
  if (e instanceof P.PressureError) {
    return new ExcelError(NUM_KINDS.has(e.kind) ? "#NUM!" : "#VALUE!", e.argument, e.reason || e.kind);
  }
  return new ExcelError("#VALUE!", "", e instanceof Error ? e.message : String(e));
}

const isMatrix = (a: Arg): a is Cell[][] => Array.isArray(a);

function number(name: string, v: Cell): number {
  if (typeof v !== "number") throw new ExcelError("#VALUE!", name, "a number is needed");
  if (!Number.isFinite(v)) throw new ExcelError("#NUM!", name, "the number is not finite");
  return v;
}

function shapeOf(names: string[], args: Arg[]): [number, number] {
  let shape: [number, number] | null = null;
  args.forEach((a, i) => {
    if (!isMatrix(a)) return;
    const s: [number, number] = [a.length, a[0]?.length ?? 0];
    if (a.some((r) => r.length !== s[1])) throw new ExcelError("#VALUE!", names[i] ?? "", "the range is not a rectangle");
    if (shape === null || (shape[0] === 1 && shape[1] === 1)) shape = s;
    else if ((s[0] !== 1 || s[1] !== 1) && (s[0] !== shape[0] || s[1] !== shape[1])) {
      throw new ExcelError("#VALUE!", names[i] ?? "", "the ranges differ in size");
    }
  });
  return shape ?? [1, 1];
}

const at = (a: Arg, r: number, c: number): Cell => (isMatrix(a) ? (a.length === 1 && a[0]?.length === 1 ? a[0][0] : a[r]?.[c]) : a);

const note = (w: { kind: string; input: string } | null): string => (w === null ? "" : `${w.kind}: ${w.input}`);
const uncertainRow = (u: { value: number; stdDev: number; warning: { kind: string; input: string } | null }): (number | string)[] => [
  u.value,
  u.stdDev,
  note(u.warning),
];

/** One cell of a result: a list of rows. */
function rowsOf(spec: Spec, result: unknown, uncertain: boolean): Matrix {
  if (!uncertain) {
    return [typeof result === "number" ? [result] : Object.values(result as Record<string, number>)];
  }
  if (spec.uout === "u") return [uncertainRow(result as Parameters<typeof uncertainRow>[0])];
  const fields = Object.values(result as Record<string, Parameters<typeof uncertainRow>[0] | null>);
  return fields.map((f) => (f === null ? ["", "", "unavailable"] : uncertainRow(f)));
}

function build(spec: Spec, names: string[], args: Arg[], uncertain: boolean): Matrix {
  const [rows, cols] = shapeOf(names, args);
  const nNum = spec.args.filter(([, k]) => k === "n").length;
  const corr = uncertain ? args[spec.args.length + nNum] : undefined;
  const per: Matrix[] = [];
  for (let r = 0; r < rows; r++) {
    for (let c = 0; c < cols; c++) {
      const obj: Json = {};
      let j = spec.args.length;
      spec.args.forEach(([name, kind], i) => {
        const v = at(args[i] as Arg, r, c);
        if (kind === "e") {
          if (typeof v !== "string" && typeof v !== "number") throw new ExcelError("#VALUE!", name, "a name or a number is needed");
          obj[name] = v;
        } else if (!uncertain) obj[name] = number(name, v);
        else {
          const sd = at(args[j++] as Arg, r, c);
          obj[name] = { value: number(name, v), stdDev: sd === undefined || sd === null || sd === "" ? 0 : number(name + "_sd", sd) };
        }
      });
      let result: unknown;
      try {
        if (uncertain && isMatrix(corr) && corr.length > 0) {
          if (!spec.propagate) throw new ExcelError("#VALUE!", "correlation", "this function has no correlation form");
          result = (pkg[spec.js + "Propagate"] as Fn)({ ...obj, correlation: corr }) as { result: unknown };
          result = (result as { result: unknown }).result;
        } else {
          result = (pkg[spec.js] as Fn)(obj);
        }
      } catch (e) {
        throw toExcelError(e);
      }
      per.push(rowsOf(spec, result, uncertain));
    }
  }
  const scalarShape = !uncertain && spec.out === "d" && (rows > 1 || cols > 1);
  if (scalarShape) return Array.from({ length: rows }, (_, r) => per.slice(r * cols, (r + 1) * cols).map((m) => m[0]?.[0] ?? ""));
  return per.flat();
}

/** The Excel function for `spec`: plain form, or the `_U` form when `uncertain`. */
export function makeFunction(spec: Spec, uncertain: boolean): (...args: Arg[]) => Matrix {
  const nNum = spec.args.filter(([, k]) => k === "n").length;
  const names = [...spec.args.map(([n]) => n), ...(uncertain ? [...spec.args.filter(([, k]) => k === "n").map(([n]) => n + "_sd"), "correlation"] : [])];
  return (...args: Arg[]) => {
    const need = spec.args.length + (uncertain ? nNum : 0);
    for (let i = 0; i < need; i++) {
      if (args[i] === undefined) throw new ExcelError("#VALUE!", names[i] ?? "", "missing argument");
    }
    return build(spec, names, args, uncertain);
  };
}
