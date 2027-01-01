package com.ricemath.pressure;

import java.lang.reflect.InvocationTargetException;
import java.lang.reflect.Method;

/** One invalid input for each function: a NaN in each number must give a PressureException. */
public final class ErrorsTest {
    private ErrorsTest() {
    }

    static Object[] args(Method m, double value, boolean measured) {
        Object[] a = new Object[m.getParameterCount()];
        for (int i = 0; i < a.length; i++) {
            Class<?> t = m.getParameterTypes()[i];
            a[i] = t == double[].class ? new double[] {value} : t.isEnum() ? t.getEnumConstants()[0] : t == Measured.class ? new Measured(value, 0.0)
                : t == double[][].class || t == Settings.class ? null : (Object) value;
        }
        return a;
    }

    public static void main(String[] argv) throws Exception {
        int checked = 0;
        for (Method m : Pressure.class.getMethods()) {
            if (m.getDeclaringClass() != Pressure.class || m.getParameterCount() == 0
                || m.getParameterTypes()[m.getParameterCount() - 1] == Settings.class) {
                continue;
            }
            for (double bad : new double[] {Double.NaN, Double.POSITIVE_INFINITY}) {
                try {
                    m.invoke(null, args(m, bad, true));
                    Check.fail(m.getName() + ": no error for " + bad);
                } catch (InvocationTargetException e) {
                    Check.that(e.getCause() instanceof PressureException, m.getName() + ": " + e.getCause());
                    if (e.getCause() instanceof PressureException p) {
                        Check.that(!p.kind().isEmpty(), m.getName() + ": no kind");
                    }
                }
            }
            checked++;
        }
        // Details: the kind, the argument and the reason of one error.
        try {
            Pressure.lameHoopStress(5e7, 0, 0.05, 0.1, 0.5);
            Check.fail("radius outside the wall: no error");
        } catch (PressureException e) {
            Check.that(e.kind().equals("OutOfRange"), "kind " + e.kind());
            Check.that(!e.argument().isEmpty(), "argument is empty");
            Check.that(!e.reason().isEmpty(), "reason is empty");
        }
        try {
            Pressure.lameHoopStress(new Measured(5e7, 1e6), Measured.exact(0), Measured.exact(0.05),
                Measured.exact(0.1), Measured.exact(0.05), new double[][] {{1}});
            Check.fail("wrong correlation size: no error");
        } catch (PressureException e) {
            Check.that(e.kind().equals("BadCorrelation"), "kind " + e.kind());
        }
        try {
            Pressure.lameHoopStress(new Measured(5e7, -1), Measured.exact(0), Measured.exact(0.05),
                Measured.exact(0.1), Measured.exact(0.05));
            Check.fail("negative standard deviation: no error");
        } catch (PressureException e) {
            Check.that(e.kind().equals("BadStdDev"), "kind " + e.kind());
        }
        Check.finish("errors", checked, 40);
    }
}
