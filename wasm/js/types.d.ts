/** A number with a standard deviation (0 means exact). */
export interface Measured { value: number; stdDev?: number }
/** A warning of a result. */
export interface Warning { kind: "nearLimit" | "outsideCalibration" | "unknown"; input: string }
/** An uncertain result. */
export interface Uncertain { value: number; stdDev: number; warning: Warning | null }
/** One output of a call with several outputs. */
export interface Field extends Uncertain {}
export type Shape = 0 | 1 | "cylinder" | "sphere";
export type Ends = 0 | 1 | 2 | "open" | "closed" | "planeStrain";
export type Edge = 0 | 1 | "clamped" | "freeTurning";
export type Criterion = 0 | 1 | "tresca" | "vonMisesClosedEnds";
