package com.ricemath.pressure;

import java.io.ByteArrayOutputStream;
import java.io.PrintStream;
import java.nio.charset.StandardCharsets;

/** Runs examples/Example.java and compares its source and its output with the user page java/README.md. */
public final class ExampleTest {
    private ExampleTest() {
    }

    public static void main(String[] argv) throws Exception {
        String page = String.join("\n", Check.lines("java/README.md"));
        Check.that(page.startsWith("<!-- user-page -->"), "README.md: the mark <!-- user-page --> is missing");
        String source = String.join("\n", Check.lines("java/examples/Example.java"));
        Check.that(page.contains(source), "README.md does not hold examples/Example.java");
        PrintStream old = System.out;
        ByteArrayOutputStream buffer = new ByteArrayOutputStream();
        System.setOut(new PrintStream(buffer, true, StandardCharsets.UTF_8));
        Class.forName("Example").getMethod("main", String[].class).invoke(null, (Object) new String[0]);
        System.setOut(old);
        String output = buffer.toString(StandardCharsets.UTF_8).replace("\r", "");
        Check.that(page.contains("```text\n" + output + "```"), "README.md does not show this output:\n" + output);
        Check.finish("example", output.split("\n").length, 3);
    }
}
