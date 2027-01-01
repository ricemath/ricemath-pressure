package com.ricemath.pressure;

import java.lang.foreign.Arena;
import java.lang.foreign.FunctionDescriptor;
import java.lang.foreign.Linker;
import java.lang.foreign.MemoryLayout;
import java.lang.foreign.MemorySegment;
import java.lang.foreign.SymbolLookup;
import java.lang.foreign.ValueLayout;
import java.lang.invoke.MethodHandle;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.attribute.PosixFilePermissions;
import java.util.Locale;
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

    @SuppressWarnings("restricted")
    private static SymbolLookup open() {
        String name = System.mapLibraryName("ricemath_pressure_capi");
        String given = System.getProperty("ricemath.pressure.lib", System.getenv("RICEMATH_PRESSURE_LIB"));
        if (given != null) {
            return SymbolLookup.libraryLookup(Path.of(given), Arena.global());
        }
        String platform = platform(System.getProperty("os.name"), System.getProperty("os.arch"));
        String resource = "/native/" + platform + "/" + name;
        try (InputStream input = Native.class.getResourceAsStream(resource)) {
            if (input == null) {
                throw new IllegalStateException("No bundled native library for " + platform
                    + "; set -Dricemath.pressure.lib or RICEMATH_PRESSURE_LIB to its path");
            }
            Path directory = privateDirectory();
            // Registered in this order: deleteOnExit removes the file before its directory.
            directory.toFile().deleteOnExit();
            Path library = directory.resolve(name);
            library.toFile().deleteOnExit();
            Files.copy(input, library);
            Arena arena = Arena.ofShared();
            try {
                SymbolLookup lookup = SymbolLookup.libraryLookup(library, arena);
                Runtime.getRuntime().addShutdownHook(new Thread(() -> {
                    arena.close();
                    try {
                        Files.deleteIfExists(library);
                        Files.deleteIfExists(directory);
                    } catch (IOException e) {
                        // deleteOnExit retries after the library has been unloaded.
                    }
                }, "ricemath-pressure-native-cleanup"));
                return lookup;
            } catch (RuntimeException | Error e) {
                arena.close();
                Files.deleteIfExists(library);
                Files.deleteIfExists(directory);
                throw e;
            }
        } catch (IOException e) {
            throw new IllegalStateException("Cannot extract native library for " + platform
                + "; set -Dricemath.pressure.lib to its path", e);
        }
    }

    private static Path privateDirectory() throws IOException {
        if (Path.of(System.getProperty("java.io.tmpdir")).getFileSystem()
            .supportedFileAttributeViews().contains("posix")) {
            return Files.createTempDirectory("ricemath-pressure-",
                PosixFilePermissions.asFileAttribute(PosixFilePermissions.fromString("rwx------")));
        }
        // The default provider creates temporary directories with owner-only access on Windows.
        return Files.createTempDirectory("ricemath-pressure-");
    }

    static String platform(String osName, String architecture) {
        String os = osName.toLowerCase(Locale.ROOT);
        os = os.startsWith("linux") ? "linux" : os.startsWith("mac") || os.startsWith("darwin") ? "macos"
            : os.startsWith("windows") ? "windows" : os.replaceAll("[^a-z0-9_]", "_");
        String arch = architecture.toLowerCase(Locale.ROOT);
        arch = switch (arch) {
            case "amd64", "x86_64" -> "x86_64";
            case "arm64", "aarch64" -> "aarch64";
            default -> arch.replaceAll("[^a-z0-9_]", "_");
        };
        return os + "-" + arch;
    }

    @SuppressWarnings("restricted")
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

    static double scalar(String name, Object... args) {
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment out = arena.allocate(8, 8);
            MemorySegment detail = arena.allocate(DETAIL, 8);
            int status = call(name, withOut(args, out, detail));
            if (status != 0) {
                fail(status, detail, name);
            }
            return out.get(ValueLayout.JAVA_DOUBLE, 0);
        }
    }

    /** Validate all lengths before writing; copy inputs so the output may alias any input. */
    static void batch(String name, String[] names, double[][] inputs, double[] out) {
        if (out == null) {
            throw PressureException.fromStatus(100, "out", "null array", 0);
        }
        int n = out.length;
        for (int i = 0; i < inputs.length; i++) {
            if (inputs[i] == null) {
                throw PressureException.fromStatus(100, names[i], "null array", 0);
            }
            if (inputs[i].length != n) {
                throw PressureException.fromStatus(13, names[i], "array length differs from output length", 0);
            }
        }
        if (n == 0) {
            return;
        }
        try (Arena arena = Arena.ofConfined()) {
            Object[] args = new Object[inputs.length + 4];
            for (int i = 0; i < inputs.length; i++) {
                args[i] = arena.allocateFrom(ValueLayout.JAVA_DOUBLE, inputs[i]);
            }
            MemoryLayout sizeT = Linker.nativeLinker().canonicalLayouts().get("size_t");
            MemorySegment values = arena.allocate(8L * n, 8);
            MemorySegment badIndex = arena.allocate(sizeT);
            MemorySegment detail = arena.allocate(DETAIL, 8);
            // The ABI of size_t follows the native pointer width, including 32-bit hosts.
            if (sizeT.byteSize() == Long.BYTES) {
                args[inputs.length] = (long) n;
            } else {
                args[inputs.length] = n;
            }
            args[inputs.length + 1] = values;
            args[inputs.length + 2] = badIndex;
            args[inputs.length + 3] = detail;
            int status = call(name, args);
            MemorySegment.copy(values, ValueLayout.JAVA_DOUBLE, 0, out, 0, n);
            if (status != 0) {
                int index = sizeT.byteSize() == Long.BYTES ? (int) badIndex.get(ValueLayout.JAVA_LONG, 0)
                    : badIndex.get(ValueLayout.JAVA_INT, 0);
                throw PressureException.batchStatus(status, text(detail, 4, 48), text(detail, 52, 64), index);
            }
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
            int status = call(name, withOut(args, out, detail));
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
                    r[i] = readUncertain(out, at + 8);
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
