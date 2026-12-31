package com.ricemath.pressure;

import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.attribute.PosixFilePermissions;

/** Exercises platform names, missing resources, override precedence and extraction permissions. */
public final class NativeLoaderTest {
    private NativeLoaderTest() {
    }

    public static void main(String[] args) throws Exception {
        if (args.length > 0 && (args[0].equals("missing") || args[0].equals("override-failure"))) {
            try {
                Native.platform("Linux", "amd64");
                throw new AssertionError("missing platform loaded");
            } catch (LinkageError e) {
                String message = (e.getCause() == null ? e : e.getCause()).getMessage();
                if (!message.contains(args[1])
                    || (args[0].equals("missing") && !message.contains("ricemath.pressure.lib"))) {
                    throw new AssertionError("missing platform diagnostic: " + message, e);
                }
                System.out.println(args[0] + ": passed");
                return;
            }
        }
        for (String[] names : new String[][] {
            {"Linux", "amd64", "linux-x86_64"},
            {"Linux", "aarch64", "linux-aarch64"},
            {"Mac OS X", "x86_64", "macos-x86_64"},
            {"Darwin", "arm64", "macos-aarch64"},
            {"Windows 11", "amd64", "windows-x86_64"},
            {"Windows 11", "arm64", "windows-aarch64"}
        }) {
            if (!Native.platform(names[0], names[1]).equals(names[2])) {
                throw new AssertionError("platform: " + names[0] + " " + names[1]);
            }
        }
        if (args.length > 0 && args[0].equals("extracted")) {
            try (var children = Files.list(Path.of(System.getProperty("java.io.tmpdir")))) {
                Path directory = children.filter(p -> p.getFileName().toString().startsWith("ricemath-pressure-"))
                    .findFirst().orElseThrow(() -> new AssertionError("no extracted library"));
                if (directory.getFileSystem().supportedFileAttributeViews().contains("posix")
                    && !Files.getPosixFilePermissions(directory)
                        .equals(PosixFilePermissions.fromString("rwx------"))) {
                    throw new AssertionError("extraction directory is not private");
                }
            }
        }
        System.out.println("native loader: passed");
    }
}
