package com.ricemath.pressure;

import java.io.IOException;
import java.lang.foreign.Arena;
import java.lang.foreign.MemorySegment;
import java.lang.foreign.ValueLayout;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/**
 * The constants of the calculation. The text of a file or of a variable goes to the parser of the C
 * library; there is no second parser here. Java opens the files and reads the environment.
 */
public final class Settings {
    /** The prefix of the environment variables. */
    public static final String ENV_PREFIX = "RICEMATH_PRESSURE_";
    private static final long SIZE;
    private static final long ALIGN;
    private static volatile Settings current;
    private static final List<String> KEYS;

    static {
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment out = arena.allocate(8, 8);
            Native.call("settings_size", out);
            SIZE = out.get(ValueLayout.JAVA_LONG, 0);
            Native.call("settings_align", out);
            ALIGN = out.get(ValueLayout.JAVA_LONG, 0);
        }
        List<String> keys = new ArrayList<>();
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment out = arena.allocate(8, 8);
            Native.call("settings_info_count", out);
            long count = out.get(ValueLayout.JAVA_LONG, 0);
            for (long i = 0; i < count; i++) {
                keys.add(info(i, 0));
            }
        }
        KEYS = List.copyOf(keys);
    }

    private final MemorySegment block;
    private final Map<String, String> origin = new LinkedHashMap<>();

    /** Makes the default settings. */
    public Settings() {
        block = Arena.ofAuto().allocate(SIZE, ALIGN);
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment detail = arena.allocate(Native.DETAIL, 8);
            run("settings_default", detail, "", block, SIZE, detail);
        }
        for (String key : KEYS) {
            origin.put(key, "default");
        }
    }

    /**
     * The default settings, then a {@code .yml} file.
     *
     * @param path the file
     * @return the settings
     */
    public static Settings fromFile(Path path) {
        Settings s = new Settings();
        s.applyFile(path);
        return s;
    }

    /**
     * The default settings, then the variables {@code RICEMATH_PRESSURE_*} of the process.
     *
     * @return the settings
     */
    public static Settings fromEnv() {
        return fromEnv(System.getenv());
    }

    /**
     * The default settings, then the variables {@code RICEMATH_PRESSURE_*} of a map.
     *
     * @param environ the variables
     * @return the settings
     */
    public static Settings fromEnv(Map<String, String> environ) {
        Settings s = new Settings();
        s.applyEnv(environ);
        return s;
    }

    /**
     * The settings that a call without a settings argument uses.
     *
     * @return the default settings of the process
     */
    public static synchronized Settings getDefault() {
        if (current == null) {
            current = new Settings();
        }
        return current;
    }

    /**
     * Sets the settings that a call without a settings argument uses.
     *
     * @param settings the new default settings
     */
    public static synchronized void setDefault(Settings settings) {
        check(settings);
        current = settings == null ? new Settings() : settings;
    }

    /** Checks the argument of a call. No formula reads a setting yet, but a broken block is an error. */
    static void check(Settings settings) {
        if (settings != null) {
            settings.validate();
        }
    }

    private void run(String name, MemorySegment detail, String key, Object... args) {
        int status = Native.call(name, args);
        if (status != 0) {
            Native.fail(status, detail, key);
        }
    }

    private int apply(String fn, String text, String label) {
        Map<String, Measured> before = snapshot();
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment applied = arena.allocate(8, 8);
            MemorySegment detail = arena.allocate(Native.DETAIL, 8);
            run(fn, detail, "", block, Native.utf8(arena, text), Native.utf8Length(text), applied, detail);
            track(before, label);
            return (int) applied.get(ValueLayout.JAVA_LONG, 0);
        }
    }

    private Map<String, Measured> snapshot() {
        Map<String, Measured> m = new LinkedHashMap<>();
        for (String key : KEYS) {
            m.put(key, get(key));
        }
        return m;
    }

    private void track(Map<String, Measured> before, String label) {
        for (String key : KEYS) {
            if (!before.get(key).equals(get(key))) {
                origin.put(key, label);
            }
        }
    }

    /**
     * Applies a {@code .yml} file. The settings stay unchanged on an error.
     *
     * @param path the file
     * @return the number of lines applied
     */
    public int applyFile(Path path) {
        String text;
        try {
            text = Files.readString(path, StandardCharsets.UTF_8);
        } catch (IOException e) {
            throw new PressureException("BadSyntax", path.toString(), e.getMessage() == null ? "" : e.getMessage(), 0);
        }
        return apply("settings_apply_yaml", text, "file " + path);
    }

    /**
     * Applies {@code .yml} text.
     *
     * @param text the text
     * @return the number of lines applied
     */
    public int applyYaml(String text) {
        return apply("settings_apply_yaml", text, "yaml text");
    }

    /**
     * Applies the text of a {@code .env} file.
     *
     * @param text the text
     * @return the number of lines applied
     */
    public int applyEnvText(String text) {
        return apply("settings_apply_env_text", text, "env text");
    }

    /**
     * Applies each variable {@code RICEMATH_PRESSURE_*}, in the order of their names.
     *
     * @param environ the variables
     * @return the number of variables applied
     */
    public int applyEnv(Map<String, String> environ) {
        int count = 0;
        for (Map.Entry<String, String> e : new TreeMap<>(environ).entrySet()) {
            if (!e.getKey().startsWith(ENV_PREFIX)) {
                continue;
            }
            Map<String, Measured> before = snapshot();
            try (Arena arena = Arena.ofConfined()) {
                MemorySegment flag = arena.allocate(4, 4);
                MemorySegment detail = arena.allocate(Native.DETAIL, 8);
                run("settings_apply_env_var", detail, e.getKey(), block, Native.utf8(arena, e.getKey()),
                    Native.utf8Length(e.getKey()), Native.utf8(arena, e.getValue()), Native.utf8Length(e.getValue()),
                    flag, detail);
                if (flag.get(ValueLayout.JAVA_INT, 0) != 0) {
                    count++;
                    track(before, "environment variable " + e.getKey());
                }
            }
        }
        return count;
    }

    /**
     * The value and the standard deviation of a key.
     *
     * @param key the key, for example {@code constants.speed_of_light}
     * @return the value
     */
    public Measured get(String key) {
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment out = arena.allocate(16, 8);
            MemorySegment detail = arena.allocate(Native.DETAIL, 8);
            run("settings_get", detail, key, block, Native.utf8(arena, key), Native.utf8Length(key), out, detail);
            return new Measured(out.get(ValueLayout.JAVA_DOUBLE, 0), out.get(ValueLayout.JAVA_DOUBLE, 8));
        }
    }

    /**
     * Sets a number. For a key {@code name_sd} the value is the standard deviation.
     *
     * @param key the key
     * @param value the value
     */
    public void set(String key, double value) {
        set(key, value, 0.0);
    }

    /**
     * Sets a number and its standard deviation.
     *
     * @param key the key
     * @param value the value
     * @param stdDev the standard deviation
     */
    public void set(String key, double value, double stdDev) {
        Map<String, Measured> before = snapshot();
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment detail = arena.allocate(Native.DETAIL, 8);
            run("settings_set", detail, key, block, Native.utf8(arena, key), Native.utf8Length(key), value, stdDev,
                detail);
        }
        track(before, "program");
    }

    /**
     * Sets a number to an exact fraction.
     *
     * @param key the key
     * @param numerator the numerator
     * @param denominator the denominator
     */
    public void setFraction(String key, long numerator, long denominator) {
        Map<String, Measured> before = snapshot();
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment detail = arena.allocate(Native.DETAIL, 8);
            run("settings_set_fraction", detail, key, block, Native.utf8(arena, key), Native.utf8Length(key),
                numerator, denominator, detail);
        }
        track(before, "program");
    }

    /**
     * Selects a named set for a group of settings.
     *
     * @param key the group, for example {@code constants}
     * @param setName the name of the set, for example {@code codata2022}
     */
    public void setNamed(String key, String setName) {
        Map<String, Measured> before = snapshot();
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment detail = arena.allocate(Native.DETAIL, 8);
            run("settings_set_named", detail, key, block, Native.utf8(arena, key), Native.utf8Length(key),
                Native.utf8(arena, setName), Native.utf8Length(setName), detail);
        }
        track(before, "program");
    }

    private static String info(long index, int field) {
        long cap = 512;
        while (true) {
            try (Arena arena = Arena.ofConfined()) {
                MemorySegment buf = arena.allocate(cap, 1);
                MemorySegment needed = arena.allocate(8, 8);
                MemorySegment detail = arena.allocate(Native.DETAIL, 8);
                int status = Native.call("settings_info", index, field, buf, cap, needed, detail);
                if (status == 0) {
                    return Native.text(buf, 0, (int) cap);
                }
                if (status != 102) {
                    Native.fail(status, detail, "settings_info");
                }
                cap = needed.get(ValueLayout.JAVA_LONG, 0) + 1;
            }
        }
    }

    /**
     * The settings as config text.
     *
     * @return the text
     */
    public String yaml() {
        long cap = 8192;
        while (true) {
            try (Arena arena = Arena.ofConfined()) {
                MemorySegment buf = arena.allocate(cap, 1);
                MemorySegment needed = arena.allocate(8, 8);
                MemorySegment detail = arena.allocate(Native.DETAIL, 8);
                int status = Native.call("settings_yaml", block, buf, cap, needed, detail);
                if (status == 0) {
                    return Native.text(buf, 0, (int) cap);
                }
                if (status != 102) {
                    Native.fail(status, detail, "settings");
                }
                cap = needed.get(ValueLayout.JAVA_LONG, 0) + 1;
            }
        }
    }

    /**
     * The FNV-1a (64 bit) hash of the config text. It is not a security hash.
     *
     * @return the fingerprint
     */
    public long fingerprint() {
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment out = arena.allocate(8, 8);
            MemorySegment detail = arena.allocate(Native.DETAIL, 8);
            run("settings_fingerprint", detail, "", block, out, detail);
            return out.get(ValueLayout.JAVA_LONG, 0);
        }
    }

    /** Checks that each value is finite and in its range. */
    public void validate() {
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment detail = arena.allocate(Native.DETAIL, 8);
            run("settings_validate", detail, "", block, detail);
        }
    }

    /**
     * An independent copy.
     *
     * @return the copy
     */
    public Settings copy() {
        Settings other = new Settings();
        other.block.copyFrom(block);
        other.origin.putAll(origin);
        return other;
    }

    /**
     * The keys of all settings.
     *
     * @return the keys, in the order of the C library
     */
    public static List<String> keys() {
        return KEYS;
    }

    /**
     * Which numbers are used: for each key the value, the standard deviation, the unit, the citation and
     * where the value came from (default, file, environment variable or program).
     *
     * @return the text
     */
    public String describe() {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < KEYS.size(); i++) {
            String key = KEYS.get(i);
            Measured m = get(key);
            sb.append(key).append(" = ").append(m.value()).append(" (standard deviation ").append(m.stdDev())
                .append(") ").append(info(i, 1)).append('\n');
            sb.append("  citation: ").append(info(i, 2)).append('\n');
            sb.append("  from: ").append(origin.get(key)).append('\n');
        }
        return sb.toString();
    }

    @Override
    public boolean equals(Object other) {
        return other instanceof Settings s && s.yaml().equals(yaml());
    }

    @Override
    public int hashCode() {
        return Long.hashCode(fingerprint());
    }

    @Override
    public String toString() {
        return "Settings(fingerprint=" + Long.toHexString(fingerprint()) + ")";
    }
}
