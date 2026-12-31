// Checked by `tsc` in strict mode (not run): the types of the calls.
import { Settings, PressureError, lameHoopStress, thickCylinderBoreCheck, lameHoopStressPropagate, pipePressureThicknessBatch, init, load } from "../index";

const plain: number = lameHoopStress({ p_i: 1, p_o: 0, r_i: 1, r_o: 2, r: 1 });
const positional: number = lameHoopStress(1, 0, 1, 2, 1);
const unc = lameHoopStress({ p_i: { value: 1, stdDev: 0.1 }, p_o: 0, r_i: 1, r_o: 2, r: 1 });
const sd: number = unc.stdDev;
const bore = thickCylinderBoreCheck({ p_i: 1, p_o: 0, r_i: 1, r_o: 2, nu: 0.3, sy: 5, ends: "closed" });
const vm: number = bore.vonMises;
const g = lameHoopStressPropagate({ p_i: 1, p_o: 0, r_i: 1, r_o: 2, r: 1, correlation: null });
const grad: number[] = g.gradient;
const batch: Float64Array = pipePressureThicknessBatch({ p: [1], d_o: [2], s: [3] });
const s = new Settings().set("x", 1, 0.1);
const fp: bigint = s.fingerprint();
try {
  s.yaml();
} catch (e) {
  if (e instanceof PressureError) {
    const k: string = e.kind;
    const a: string = e.argument;
    const r: string = e.reason;
    void [k, a, r];
  }
}
// @ts-expect-error a wrong argument type is an error
lameHoopStress({ p_i: "1", p_o: 0, r_i: 1, r_o: 2, r: 1 });
void [plain, positional, sd, vm, grad, batch, fp, init];

// Both loading names accept no argument or explicit bytes.
void [load(), init(), load(new Uint8Array())];
