package com.ricemath.pressure;

import java.lang.foreign.Arena;
import java.lang.foreign.FunctionDescriptor;
import java.lang.foreign.Linker;
import java.lang.foreign.MemoryLayout;
import java.lang.foreign.MemorySegment;
import java.lang.foreign.SymbolLookup;
import java.lang.foreign.ValueLayout;
import java.lang.invoke.MethodHandle;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/** The calls into the C library (Foreign Function and Memory API). Not for direct use. */
final class Native {
    /** Size of rm_pressure_detail. */
    static final long DETAIL = 128;
    private static final Map<String, MethodHandle> HANDLES = new ConcurrentHashMap<>();
    private static final SymbolLookup LOOKUP = open();

    private Native() {
    }

    private static SymbolLookup open() {
        String name = System.mapLibraryName("ricemath_pressure_capi");
        String given = System.getProperty("ricemath.pressure.lib", System.getenv("RICEMATH_PRESSURE_LIB"));
        Path dir = Path.of("").toAbsolutePath();
        while (given == null && dir != null) {
            for (String folder : List.of("target/release", "target/debug", "lib")) {
                Path candidate = dir.resolve(folder).resolve(name);
                if (Files.isRegularFile(candidate)) {
                    given = candidate.toString();
                }
                if (given != null) {
                    break;
                }
            }
            dir = dir.getParent();
        }
        if (given == null) {
            throw new IllegalStateException("C library " + name + " not found; set RICEMATH_PRESSURE_LIB or "
                + "-Dricemath.pressure.lib to its path");
        }
        return SymbolLookup.libraryLookup(Path.of(given), Arena.global());
    }

    static MethodHandle handle(String name, FunctionDescriptor descriptor) {
        return HANDLES.computeIfAbsent(name + descriptor, k -> LOOKUP.find("rm_pressure_" + name)
            .map(s -> Linker.nativeLinker().downcallHandle(s, descriptor))
            .orElseThrow(() -> new IllegalStateException("no C function rm_pressure_" + name)));
    }

    /** Calls a function. Arguments: Double, Integer, MemorySegment or Long. The status is the result. */
    static int call(String name, Object... args) {
        MemoryLayout[] layouts = new MemoryLayout[args.length];
        for (int i = 0; i < args.length; i++) {
            Object a = args[i];
            layouts[i] = a instanceof Double ? ValueLayout.JAVA_DOUBLE : a instanceof Integer ? ValueLayout.JAVA_INT
                : a instanceof Long ? ValueLayout.JAVA_LONG : ValueLayout.ADDRESS;
        }
        try {
            return (int) handle(name, FunctionDescriptor.of(ValueLayout.JAVA_INT, layouts)).invokeWithArguments(args);
        } catch (RuntimeException | Error e) {
            throw e;
        } catch (Throwable t) {
            throw new IllegalStateException(t);
        }
    }

    static String text(MemorySegment s, long offset, int max) {
        int n = 0;
        while (n < max && s.get(ValueLayout.JAVA_BYTE, offset + n) != 0) {
            n++;
        }
        return new String(s.asSlice(offset, n).toArray(ValueLayout.JAVA_BYTE), StandardCharsets.UTF_8);
    }

    /** Throws the error that the detail block describes. */
    static void fail(int status, MemorySegment detail, String fallback) {
        String argument = text(detail, 4, 48);
        throw PressureException.fromStatus(status, argument.isEmpty() ? fallback : argument, text(detail, 52, 64),
            detail.get(ValueLayout.JAVA_INT, 116));
    }

    static MemorySegment utf8(Arena arena, String s) {
        return arena.allocateFrom(s, StandardCharsets.UTF_8);
    }

    static long utf8Length(String s) {
        return s.getBytes(StandardCharsets.UTF_8).length;
    }

    private static Object[] withOut(Object[] args, MemorySegment out, MemorySegment detail) {
        Object[] all = java.util.Arrays.copyOf(args, args.length + 2);
        all[args.length] = out;
        all[args.length + 1] = detail;
        return all;
    }

    private static Object[] boxed(Object[] args) {
        Object[] r = new Object[args.length];
        for (int i = 0; i < args.length; i++) {
            r[i] = args[i];
        }
        return r;
    }

    static double scalar(String name, Object... args) {
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment out = arena.allocate(8, 8);
            MemorySegment detail = arena.allocate(DETAIL, 8);
            int status = call("" + name, withOut(boxed(args), out, detail));
            if (status != 0) {
                fail(status, detail, name);
            }
            return out.get(ValueLayout.JAVA_DOUBLE, 0);
        }
    }

    /** Layout: d for a double, i for an int32. Returns each field as a double. */
    static double[] record(String name, String layout, Object... args) {
        try (Arena arena = Arena.ofConfined()) {
            long[] offsets = new long[layout.length()];
            long at = 0;
            for (int i = 0; i < offsets.length; i++) {
                long size = layout.charAt(i) == 'd' ? 8 : 4;
                at = (at + size - 1) / size * size;
                offsets[i] = at;
                at += size;
            }
            MemorySegment out = arena.allocate((at + 7) / 8 * 8, 8);
            MemorySegment detail = arena.allocate(DETAIL, 8);
            int status = call(name, withOut(boxed(args), out, detail));
            if (status != 0) {
                fail(status, detail, name);
            }
            double[] r = new double[offsets.length];
            for (int i = 0; i < r.length; i++) {
                r[i] = layout.charAt(i) == 'd' ? out.get(ValueLayout.JAVA_DOUBLE, offsets[i])
                    : out.get(ValueLayout.JAVA_INT, offsets[i]);
            }
            return r;
        }
    }

    private static Uncertain readUncertain(MemorySegment s, long at) {
        int kind = s.get(ValueLayout.JAVA_INT, at + 16);
        Warning warning = switch (kind) {
            case 0 -> null;
            case 1 -> new Warning("near_limit", text(s, at + 20, 48));
            case 2 -> new Warning("outside_calibration", text(s, at + 20, 48));
            default -> new Warning("kind_" + kind, text(s, at + 20, 48));
        };
        return new Uncertain(s.get(ValueLayout.JAVA_DOUBLE, at), s.get(ValueLayout.JAVA_DOUBLE, at + 8), warning);
    }

    private static Uncertain[] propagate(String name, Measured[] numbers, double[][] correlation, int[] ints,
        int outputs, boolean fields) {
        int n = numbers.length;
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment values = arena.allocate(8L * n, 8);
            MemorySegment sds = arena.allocate(8L * n, 8);
            for (int i = 0; i < n; i++) {
                values.setAtIndex(ValueLayout.JAVA_DOUBLE, i, numbers[i].value());
                sds.setAtIndex(ValueLayout.JAVA_DOUBLE, i, numbers[i].stdDev());
            }
            MemorySegment corr = MemorySegment.NULL;
            if (correlation != null) {
                corr = arena.allocate(8L * n * n, 8);
                if (correlation.length != n) {
                    throw new PressureException("BadCorrelation", "correlation", "need " + n + " x " + n + " values", 0);
                }
                for (int i = 0; i < n; i++) {
                    if (correlation[i].length != n) {
                        throw new PressureException("BadCorrelation", "correlation", "need " + n + " x " + n
                            + " values", 0);
                    }
                    for (int j = 0; j < n; j++) {
                        corr.setAtIndex(ValueLayout.JAVA_DOUBLE, (long) i * n + j, correlation[i][j]);
                    }
                }
            }
            long slot = fields ? 80 : 72;
            MemorySegment out = arena.allocate(slot * outputs, 8);
            MemorySegment gradient = arena.allocate(8L * n * outputs, 8);
            MemorySegment detail = arena.allocate(DETAIL, 8);
            Object[] args = new Object[3 + ints.length + 3];
            args[0] = values;
            args[1] = sds;
            args[2] = corr;
            for (int i = 0; i < ints.length; i++) {
                args[3 + i] = ints[i];
            }
            args[3 + ints.length] = out;
            args[4 + ints.length] = gradient;
            args[5 + ints.length] = detail;
            int status = call(name + "_propagate", args);
            if (status != 0) {
                fail(status, detail, name);
            }
            Uncertain[] r = new Uncertain[outputs];
            for (int i = 0; i < outputs; i++) {
                long at = slot * i;
                if (fields) {
                    int st = out.get(ValueLayout.JAVA_INT, at);
                    if (st != 0) {
                        throw PressureException.fromStatus(st, name, "an output failed", 0);
                    }
                    at += 8;
                    r[i] = readUncertain(out, at - 8 + 8 - 8 + 0 == at ? at : at);
                } else {
                    r[i] = readUncertain(out, at);
                }
            }
            return r;
        }
    }

    static Uncertain uncertainScalar(String name, Measured[] numbers, double[][] correlation, int[] ints) {
        return propagate(name, numbers, correlation, ints, 1, false)[0];
    }

    static Uncertain[] uncertainFields(String name, Measured[] numbers, double[][] correlation, int[] ints, int k) {
        return propagate(name, numbers, correlation, ints, k, true);
    }
}
