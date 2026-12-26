package com.ricemath.pressure;

import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.atomic.AtomicInteger;

/** Four threads call the library at the same time; each result must be the same as the single call. */
public final class ThreadsTest {
    private ThreadsTest() {
    }

    public static void main(String[] argv) throws Exception {
        double want = Pressure.lameHoopStress(5e7, 0, 0.05, 0.1, 0.05);
        Uncertain wantU = Pressure.lameHoopStress(new Measured(5e7, 1e6), Measured.exact(0), Measured.exact(0.05),
            Measured.exact(0.1), Measured.exact(0.05));
        AtomicInteger bad = new AtomicInteger();
        AtomicInteger done = new AtomicInteger();
        List<Thread> threads = new ArrayList<>();
        for (int t = 0; t < 4; t++) {
            Thread thread = new Thread(() -> {
                Settings own = new Settings();
                for (int i = 0; i < 2000; i++) {
                    own.set("constants.speed_of_light", 3e8 + i);
                    if (Pressure.lameHoopStress(5e7, 0, 0.05, 0.1, 0.05) != want
                        || !Pressure.lameHoopStress(new Measured(5e7, 1e6), Measured.exact(0), Measured.exact(0.05),
                            Measured.exact(0.1), Measured.exact(0.05)).equals(wantU)
                        || own.get("constants.speed_of_light").value() != 3e8 + i) {
                        bad.incrementAndGet();
                    }
                    done.incrementAndGet();
                }
            });
            threads.add(thread);
            thread.start();
        }
        for (Thread thread : threads) {
            thread.join();
        }
        Check.that(bad.get() == 0, bad.get() + " wrong results");
        Check.finish("threads", done.get(), 8000);
    }
}
