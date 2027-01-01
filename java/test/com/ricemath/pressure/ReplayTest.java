package com.ricemath.pressure;

import java.lang.reflect.InvocationTargetException;
import java.lang.reflect.Method;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.ArrayList;
import java.util.Arrays;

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

    private static Method batchMethod(Method scalar) throws NoSuchMethodException {
        Class<?>[] types = new Class<?>[scalar.getParameterCount() + 1];
        Arrays.fill(types, double[].class);
        return Pressure.class.getMethod(scalar.getName() + "Batch", types);
    }

    private static Object[] columns(List<double[]> rows, int n) {
        Object[] args = new Object[rows.getFirst().length + 1];
        for (int k = 0; k < args.length - 1; k++) {
            double[] column = new double[n];
            for (int i = 0; i < n; i++) {
                column[i] = rows.get(i % rows.size())[k];
            }
            args[k] = column;
        }
        args[args.length - 1] = new double[n];
        return args;
    }

    private static PressureException invocationError(Method batch, Object[] args) throws Exception {
        try {
            batch.invoke(null, args);
            throw new AssertionError(batch.getName() + ": expected an error");
        } catch (InvocationTargetException e) {
            if (e.getCause() instanceof PressureException error) {
                return error;
            }
            throw e;
        }
    }

    /** Given oracle columns, batches replay each row and preserve scalar bits, even with aliased output. */
    private static int batchReplay(String[] argv) throws Exception {
        int checked = 0;
        for (Method batch : Pressure.class.getMethods()) {
            if (!batch.getName().endsWith("Batch")) {
                continue;
            }
            String name = batch.getName().substring(0, batch.getName().length() - 5);
            Method scalar = find(name);
            Check.that(batch.equals(batchMethod(scalar)), name + ": array signature");
            List<double[]> rows = new ArrayList<>();
            List<Double> expected = new ArrayList<>();
            for (String file : List.of("piping", "thickness")) {
                List<String> lines = argv.length == 0 ? Check.lines("tests/data/" + file + ".tsv")
                    : Files.readAllLines(Path.of(argv[0], file + ".tsv"));
                for (String line : lines.subList(1, lines.size())) {
                    String[] c = line.split("\t");
                    if (c.length >= 6 && camel(c[0]).equals(name)) {
                        rows.add(Arrays.stream(c[3].split(";")).mapToDouble(Double::parseDouble).toArray());
                        expected.add(Double.parseDouble(c[5]));
                    }
                }
            }
            Check.that(!rows.isEmpty(), name + ": oracle rows");
            if (rows.isEmpty()) {
                continue;
            }
            for (int n : new int[] {0, 1, rows.size(), 63, 64, 65}) {
                Object[] args = columns(rows, n);
                batch.invoke(null, args);
                double[] out = (double[]) args[args.length - 1];
                for (int i = 0; i < n; i++) {
                    double[] row = rows.get(i % rows.size());
                    Object[] values = Arrays.stream(row).boxed().toArray();
                    double want = (double) scalar.invoke(null, values);
                    Check.that(Double.doubleToLongBits(out[i]) == Double.doubleToLongBits(want), name + ": scalar bits");
                    double scale = Arrays.stream(row).map(Math::abs).max().orElseThrow();
                    Check.that(close(out[i], expected.get(i % rows.size()), scale), name + ": oracle replay");
                    checked++;
                }
                args[args.length - 1] = args[0];
                batch.invoke(null, args);
                Check.that(Arrays.equals(out, (double[]) args[0]), name + ": aliased output");
            }
            // Given two invalid rows, all other rows are still written and the first error has its index.
            Object[] mixed = columns(rows, 5);
            double[] first = (double[]) mixed[0];
            first[1] = Double.NaN;
            first[3] = Double.POSITIVE_INFINITY;
            PressureException error = invocationError(batch, mixed);
            Object[] invalid = Arrays.stream(rows.get(1 % rows.size())).boxed().toArray();
            invalid[0] = Double.NaN;
            PressureException scalarError = invocationError(scalar, invalid);
            Check.that(error.kind().equals(scalarError.kind()) && error.argument().equals(scalarError.argument())
                && error.reason().equals(scalarError.reason()) && error.elementIndex() == 1, name + ": first error");
            double[] result = (double[]) mixed[mixed.length - 1];
            for (int i = 0; i < result.length; i++) {
                if (i == 1 || i == 3) {
                    Check.that(Double.isNaN(result[i]), name + ": invalid row is NaN");
                } else {
                    Object[] values = Arrays.stream(rows.get(i % rows.size())).boxed().toArray();
                    Check.that(Double.doubleToLongBits(result[i])
                        == Double.doubleToLongBits((double) scalar.invoke(null, values)), name + ": valid row after error");
                }
            }
            // Every column is validated before writing; a null output is a structured error too.
            for (int k = 0; k < mixed.length - 1; k++) {
                Object[] args = columns(rows, 1);
                double[] out = (double[]) args[args.length - 1];
                double[] before = out.clone();
                args[k] = new double[0];
                error = invocationError(batch, args);
                Check.that(error.kind().equals("LengthMismatch") && error.elementIndex() == -1,
                    name + ": length error");
                Check.that(Arrays.equals(out, before), name + ": length error preserves output");
                args[k] = null;
                error = invocationError(batch, args);
                Check.that(error.kind().equals("NullPointer"), name + ": null input");
                Check.that(Arrays.equals(out, before), name + ": null input preserves output");
            }
            Object[] negative = columns(rows, 1);
            int positiveArgument = name.equals("pipeBendingStress") ? 4 : 1;
            ((double[]) negative[positiveArgument])[0] = -rows.getFirst()[positiveArgument];
            invalid = Arrays.stream(rows.getFirst()).boxed().toArray();
            invalid[positiveArgument] = -rows.getFirst()[positiveArgument];
            scalarError = invocationError(scalar, invalid);
            error = invocationError(batch, negative);
            Check.that(error.kind().equals(scalarError.kind()) && error.argument().equals(scalarError.argument())
                && error.reason().equals(scalarError.reason()) && error.elementIndex() == 0,
                name + ": finite domain error");
            Check.that(Double.isNaN(((double[]) negative[negative.length - 1])[0]), name + ": domain error is NaN");
            Object[] args = columns(rows, 1);
            args[args.length - 1] = null;
            Check.that(invocationError(batch, args).kind().equals("NullPointer"), name + ": null output");
            checked++;
        }
        return checked;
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
        int batches = batchReplay(argv);
        Check.that(batches > 0, "batch replay must run");
        Check.finish("replay", rows + batches, 100);
    }
}
