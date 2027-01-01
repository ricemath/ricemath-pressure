# Java pressure batch calls

New static methods of `com.ricemath.pressure.Pressure`:

- `void pipePressureThicknessBatch(double[] p, double[] dO, double[] s, double[] out)`
- `void pipePressureThicknessSimpleBatch(double[] p, double[] dO, double[] s, double[] out)`
- `void pipeBendingStressBatch(double[] mIn, double[] mOut, double[] iIn, double[] iOut, double[] z, double[] out)`
- `void pipeDisplacementStressBatch(double[] sA, double[] sB, double[] sT, double[] out)`
- `void saddleShearStressBatch(double[] v, double[] r, double[] t, double[] out)`
- `void saddleLongitudinalStressBatch(double[] m, double[] r, double[] t, double[] k1, double[] out)`
- `void cylinderThicknessHoopBatch(double[] p, double[] r, double[] s, double[] e, double[] out)`
- `void cylinderPressureHoopBatch(double[] t, double[] r, double[] s, double[] e, double[] out)`

`PressureException.elementIndex()` reports the first invalid element, or -1 for other errors.
All arrays have the output length. Null and length validation leave the output unchanged.
Input copies allow the output to alias an input. Valid elements are written even when another element fails.

Accuracy: the replay test checks zero ULP difference from scalar calls for all eight methods,
using oracle rows from `tests/data/piping.tsv` and `tests/data/thickness.tsv` and lengths
0, 1, the fixture row count, 63, 64 and 65. Oracle agreement uses the existing Java replay
tolerance: 1e-9 relative plus 1e-12 times the largest input magnitude.
No formulas or coefficients were added. Other language gaps and uncertain forms are outside this task.

Integration: the Kotlin generator reads the Java API. It now maps array inputs to
`DoubleArray` and void results to `Unit`, and forwards batch calls without a settings
argument. Its existing language replay test covers all eight generated calls against
the oracle rows, exact scalar bits, empty arrays and aliased output. Kotlin header
coverage checks the generated array signatures.
