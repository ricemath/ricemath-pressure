# Pressure NuGet package

No Rust signatures or formulas changed. The package ID is `RiceMath.Pressure`; the assembly
and namespace remain `Ricemath.Pressure`. Package metadata uses the version of Cargo.toml.
The package contains the C# README, XML documentation and the native libraries supplied
through `NativeDir` under `runtimes/<rid>/native/`.

`bash csharp/pack.sh [native-dir]` checks the metadata and the bytes of every native asset.
It restores the replay with the package folder as its sole source and a fresh package cache.
The replay uses the existing generated `tests/data/*.tsv` files and `spec/config_cases.tsv`,
checks the C header coverage, invalid inputs, uncertain forms, gradients, arrays, settings,
threads and README example. Its numeric comparison is unchanged: relative tolerance 1e-9
plus absolute tolerance 1e-6. The local package replay passed all 1116 checks. This task adds no numeric fixture or accuracy claim.

The workflow builds Linux x64 and ARM64, macOS Intel and Apple silicon, and Windows x64.
Every package job combines all five native libraries and replays on its own platform.
Only the Linux x64 job uploads the package artifact. Publishing, signing and other runtime
identifiers are outside this task. The local gate part builds the release C library before
packing and replaying for the host platform.
