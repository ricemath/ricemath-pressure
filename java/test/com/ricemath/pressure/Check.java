package com.ricemath.pressure;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

/** Small helpers of the test programs: count failures and find the repository. */
final class Check {
    private static int failures;

    private Check() {
    }

    static Path root() {
        Path dir = Path.of("").toAbsolutePath();
        while (dir != null && !Files.isRegularFile(dir.resolve("capi/include/ricemath_pressure.h"))) {
            dir = dir.getParent();
        }
        if (dir == null) {
            throw new IllegalStateException("run the tests inside the repository");
        }
        return dir;
    }

    static List<String> lines(String file) {
        try {
            return Files.readAllLines(root().resolve(file));
        } catch (java.io.IOException e) {
            throw new IllegalStateException(e);
        }
    }

    static void fail(String message) {
        failures++;
        System.out.println("FAIL: " + message);
    }

    static void that(boolean ok, String message) {
        if (!ok) {
            fail(message);
        }
    }

    /** Prints the result and exits with 1 when something failed or when too little was checked. */
    static void finish(String name, int checked, int minimum) {
        if (checked < minimum) {
            fail("only " + checked + " checks, expected at least " + minimum);
        }
        System.out.println(name + ": " + checked + " checks, " + failures + " failures");
        System.exit(failures == 0 ? 0 : 1);
    }
}
