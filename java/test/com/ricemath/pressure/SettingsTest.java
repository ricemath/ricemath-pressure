package com.ricemath.pressure;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Map;

/** Replays spec/config_cases.tsv and tests the calls of Settings. */
public final class SettingsTest {
    private SettingsTest() {
    }

    static String unescape(String s) {
        return s.replace("\\n", "\n").replace("\\r", "\r").replace("\\t", "\t");
    }

    public static void main(String[] argv) throws Exception {
        int cases = 0;
        for (String line : Check.lines("spec/config_cases.tsv")) {
            if (line.isEmpty() || line.startsWith("#")) {
                continue;
            }
            String[] c = line.split("\t", -1);
            Settings s = new Settings();
            String[] want = c[3].split(" ");
            try {
                int n = c[1].equals("yaml") ? s.applyYaml(unescape(c[2])) : s.applyEnvText(unescape(c[2]));
                Check.that(want[0].equals("ok") && Integer.parseInt(want[1]) == n, c[0] + ": applied " + n + ", expected " + c[3]);
            } catch (PressureException e) {
                Check.that(want[0].equals("error") && e.kind().equals(want[1]) && e.line() == Integer.parseInt(want[2]),
                    c[0] + ": " + e.getMessage() + ", expected " + c[3]);
            }
            for (String check : c.length > 4 ? c[4].split(";") : new String[0]) {
                if (check.isEmpty()) {
                    continue;
                }
                String[] kv = check.split("=");
                String[] vs = kv[1].split(" ");
                Measured m = s.get(kv[0]);
                Check.that(m.value() == Double.parseDouble(vs[0]) && m.stdDev() == Double.parseDouble(vs[1]),
                    c[0] + " " + kv[0] + ": " + m);
            }
            cases++;
        }
        // File, environment, default, copy, yaml round trip, describe.
        Path file = Files.createTempFile("pressure", ".yml");
        Files.writeString(file, "pressure:\n  constants.speed_of_light: 3e8\n");
        Settings fromFile = Settings.fromFile(file);
        Files.delete(file);
        Check.that(fromFile.get("constants.speed_of_light").value() == 3e8, "from file");
        Settings fromEnv = Settings.fromEnv(Map.of("RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT", "3e8", "PATH", "/x"));
        Check.that(fromEnv.equals(fromFile), "from env equals from file");
        Check.that(!fromEnv.equals(new Settings()), "changed differs from default");
        Settings copy = fromEnv.copy();
        copy.set("constants.speed_of_light", 2.9e8);
        Check.that(fromEnv.get("constants.speed_of_light").value() == 3e8, "copy is independent");
        Settings round = new Settings();
        round.applyYaml(fromFile.yaml());
        Check.that(round.fingerprint() == fromFile.fingerprint(), "yaml round trip");
        Settings.setDefault(fromFile);
        Check.that(Settings.getDefault() == fromFile, "set default");
        Settings.setDefault(null);
        Check.that(fromFile.describe().contains("from: file "), "describe names the file");
        Check.that(new Settings().describe().contains("from: default"), "describe names the default");
        Check.that(Settings.keys().size() > 0, "keys");
        try {
            new Settings().setNamed("constants", "codata1900");
            Check.fail("unknown set: no error");
        } catch (PressureException e) {
            Check.that(e.kind().equals("UnknownSet"), "kind " + e.kind());
        }
        Check.finish("settings", cases, 41);
    }
}
