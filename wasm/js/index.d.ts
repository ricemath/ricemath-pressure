export * from "./types";
export * from "./functions";

/** Loads the adjacent module by default, or the given bytes, module or response. Call it once first. */
export function init(source?: BufferSource | WebAssembly.Module | Response | Promise<BufferSource | WebAssembly.Module | Response>): Promise<void>;

/** Loads the module; the same call as init. */
export const load: typeof init;

/** The error of a call. */
export class PressureError extends Error {
  /** The error kind, for example `OutOfRange`, `BadNumber` or `UnknownKey`. */
  kind: string;
  /** The status code of the C library. */
  status: number;
  /** The name of the argument or setting, or "". */
  argument: string;
  /** The reason in plain words. */
  reason: string;
  /** The line of a config text, or 0. */
  line: number;
  /** For a batch call: the index of the first bad row. */
  index?: number;
}

/** One entry of the table of settings. */
export interface SettingInfo { key: string; unit: string; citation: string; locator: string; text: string }
export function settingsInfo(): SettingInfo[];

/** Settings of the library. The package reads no file and no environment itself. */
export class Settings {
  constructor();
  get(key: string): { value: number; stdDev: number };
  set(key: string, value: number, stdDev?: number): this;
  setFraction(key: string, num: number | bigint, den: number | bigint): this;
  setNamed(key: string, setKey: string): this;
  applyYaml(text: string): number;
  applyEnvText(text: string): number;
  applyEnv(env: Record<string, string | undefined>): number;
  static fromYaml(text: string): Settings;
  static fromEnvText(text: string): Settings;
  validate(): void;
  yaml(): string;
  fingerprint(): bigint;
}
