package com.ricemath.pressure;

import java.lang.reflect.InvocationTargetException;
import java.lang.reflect.Method;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

/** Replays the reference rows of tests/data/*.tsv, the same data as the other languages. */
public final class ReplayTest {
    private ReplayTest() {
    }

    static String camel(String snake) {
        StringBuilder sb = new StringBuilder();
        for (String w : snake.split("_")) {
            sb.append(sb.length() == 0 ? w : Character.toUpperCase(w.charAt(0)) + w.substring(1));
        }
        return sb.toString();
    }

    static Method find(String name) {
        for (Method m : Pressure.class.getMethods()) {
            boolean plain = m.getParameterCount() > 0;
            for (Class<?> t : m.getParameterTypes()) {
                plain &= t == double.class || t.isEnum();
            }
            if (plain && m.getName().equals(name)) {
                return m;
            }
        }
        return null;
    }

    static Object member(Class<?> type, String option) {
        Object contains = null;
        for (Object c : type.getEnumConstants()) {
            String n = c.toString().toLowerCase(java.util.Locale.ROOT);
            if (n.equals(option)) {
                return c;
            }
            if (n.contains(option)) {
                contains = c;
            }
        }
        return contains;
    }

    static Object[] arguments(Method m, String[] values, String[] options, boolean measured) {
        Object[] args = new Object[m.getParameterCount()];
        int v = 0;
        int o = 0;
        for (int i = 0; i < args.length; i++) {
            Class<?> t = m.getParameterTypes()[i];
            if (t.isEnum()) {
                args[i] = member(t, options[o++]);
            } else {
                double x = Double.parseDouble(values[v++]);
                args[i] = measured ? new Measured(x, 0.0) : (Object) x;
            }
        }
        return args;
    }

    static double field(Object result, String name) throws ReflectiveOperationException {
        if (result instanceof Double d) {
            return d;
        }
        Object v = result.getClass().getMethod(camel(name)).invoke(result);
        return v instanceof Number n ? n.doubleValue() : v instanceof Boolean b ? (b ? 1 : 0) : Double.NaN;
    }

    /** Relative 1e-9; a result near 0 may differ by 1e-12 of the largest input (cancellation). */
    static boolean close(double got, double want, double scale) {
        return Math.abs(got - want) <= 1e-9 * Math.abs(want) + 1e-12 * scale;
    }

    public static void main(String[] argv) throws Exception {
        int rows = 0;
        for (String file : List.of("cylinder", "thickness", "external", "piping")) {
            List<String> lines = argv.length == 0 ? Check.lines("tests/data/" + file + ".tsv")
                : Files.readAllLines(Path.of(argv[0], file + ".tsv"));
            for (String line : lines.subList(1, lines.size())) {
                String[] c = line.split("\t");
                if (c.length < 6) {
                    continue;
                }
                Method m = find(camel(c[0]));
                if (m == null) {
                    Check.fail("no method for " + c[0]);
                    continue;
                }
                String[] options = c[2].equals("-") ? new String[0] : c[2].split(":");
                String[] values = c[3].split(";");
                double scale = 0;
                for (String v : values) {
                    scale = Math.max(scale, Math.abs(Double.parseDouble(v)));
                }
                try {
                    Object got = m.invoke(null, arguments(m, values, options, false));
                    double want = Double.parseDouble(c[5]);
                    Check.that(close(field(got, c[4]), want, scale), c[0] + " " + c[1] + " " + c[4] + ": got "
                        + field(got, c[4]) + ", expected " + want);
                    Method u = null;
                    for (Method k : Pressure.class.getMethods()) {
                        if (k.getName().equals(m.getName()) && k.getParameterCount() == m.getParameterCount()
                            && k.getReturnType().getSimpleName().contains("Uncertain")
                            && k.getParameterTypes()[0] == Measured.class) {
                            u = k;
                        }
                    }
                    if (u != null) {
                        Object gu = u.invoke(null, arguments(u, values, options, true));
                        double wantU = field(gu instanceof Uncertain ? gu : gu.getClass().getMethod(camel(c[4])).invoke(gu), "value");
                        Check.that(close(wantU, want, scale), c[0] + " " + c[1] + " uncertain form: " + wantU);
                    }
                    rows++;
                } catch (InvocationTargetException e) {
                    Check.fail(c[0] + " " + c[1] + ": " + e.getCause());
                }
            }
        }
        Check.finish("replay", rows, 100);
    }
}
