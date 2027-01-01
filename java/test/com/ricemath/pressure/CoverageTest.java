package com.ricemath.pressure;

import java.lang.reflect.Method;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.TreeSet;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/** Reads the C header: each function and each uncertain form of it must exist in Java. */
public final class CoverageTest {
    private CoverageTest() {
    }

    public static void main(String[] argv) {
        Set<String> plain = new TreeSet<>();
        Set<String> uncertain = new TreeSet<>();
        Set<String> batches = new TreeSet<>();
        Pattern p = Pattern.compile("^int32_t rm_pressure_(\\w+)\\(", Pattern.MULTILINE);
        Matcher m = p.matcher(String.join("\n", Check.lines("capi/include/ricemath_pressure.h")));
        while (m.find()) {
            String n = m.group(1);
            if (n.endsWith("_batch")) {
                batches.add(n);
                continue;
            }
            if (n.startsWith("settings_") || n.endsWith("_u")) {
                continue;
            }
            if (n.endsWith("_propagate")) {
                uncertain.add(n.substring(0, n.length() - 10));
            } else {
                plain.add(n);
            }
        }
        Check.that(!plain.isEmpty(), "no function found in the header");
        Check.that(!uncertain.isEmpty(), "no uncertain form found in the header");
        int checked = 0;
        for (String name : plain) {
            String java = ReplayTest.camel(name);
            boolean hasPlain = false;
            boolean hasSettings = false;
            boolean hasUncertain = false;
            boolean hasCorrelation = false;
            for (Method method : Pressure.class.getMethods()) {
                if (!method.getName().equals(java)) {
                    continue;
                }
                Class<?>[] t = method.getParameterTypes();
                hasSettings |= t[t.length - 1] == Settings.class;
                hasCorrelation |= t[t.length - 1] == double[][].class;
                hasUncertain |= List.of(t).contains(Measured.class);
                hasPlain |= t[0] == double.class || t[0].isEnum();
            }
            Check.that(hasPlain && hasSettings, name + ": plain call or settings call missing");
            Check.that(uncertain.contains(name) == hasUncertain, name + ": uncertain form differs from the header");
            Check.that(uncertain.contains(name) == hasCorrelation, name + ": correlation form differs from the header");
            checked++;
        }
        for (String name : batches) {
            Method scalar = ReplayTest.find(ReplayTest.camel(name.substring(0, name.length() - 6)));
            Check.that(scalar != null, name + ": scalar missing");
            if (scalar == null) {
                continue;
            }
            Class<?>[] types = new Class<?>[scalar.getParameterCount() + 1];
            java.util.Arrays.fill(types, double[].class);
            try {
                Method batch = Pressure.class.getMethod(ReplayTest.camel(name), types);
                Check.that(batch.getReturnType() == void.class, name + ": caller supplies output");
            } catch (NoSuchMethodException e) {
                Check.fail(name + ": batch missing");
            }
            checked++;
        }
        Check.that(batches.size() == 8, "expected eight header batch calls");
        for (String name : uncertain) {
            Check.that(plain.contains(name), name + ": uncertain form without plain function");
        }
        System.out.println(String.format(Locale.ROOT, "header: %d functions, %d with uncertainty", plain.size(),
            uncertain.size()));
        Check.finish("coverage", checked, 1);
    }
}
