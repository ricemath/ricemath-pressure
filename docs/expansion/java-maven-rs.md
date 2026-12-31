# Java archive and Maven workflow

The Java API signatures remain unchanged. The package coordinates are
`com.ricemath:ricemath-pressure`, with the version checked against `Cargo.toml`.
Maven compiles the existing `java/src` and `java/generated` trees and attaches source and javadoc
archives. Native resources have the form `native/<os>-<arch>/<file>`.

The default loader extracts the selected resource into a private temporary directory and holds
the native lookup in a shared arena. A shutdown hook closes the arena and removes the native file
and directory. The property `ricemath.pressure.lib` takes priority over `RICEMATH_PRESSURE_LIB`.
An explicit override bypasses resource extraction. Unsupported platforms report the platform and
override property.

The offline gate step assembles a jar with this host's native library using the JDK `jar` tool.
It replays the existing generator-produced oracle rows from a directory outside the build tree,
with library variables and JVM option variables removed. Accuracy uses the existing replay bound:
relative error at most 1e-9 plus 1e-12 times the largest input for cancellation near zero.
The local jar replay passed all 324 checks with zero failures at this bound. Loader checks also
passed for extraction permissions, shutdown cleanup, missing resources and override precedence.
The Rust contract test also changes a temporary POM version and proves that the version guard fails.

The workflow retains the supplied five native runners. Each runner collects the existing independent
oracle TSV inputs, rather than an example executable that this repository does not contain.
Assembly collects all five libraries into one jar. All runners replay that assembled jar before
the tag-only publish job can run. Source and javadoc archives accompany the main archive.

No mathematical formula, coefficient, Rust API or dependency changes. Windows aarch64 is recognized
but not bundled. Cross-platform runner execution and the full project gate remain merge checks;
this task does not publish an artifact.
