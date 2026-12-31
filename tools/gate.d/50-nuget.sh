step "C#: NuGet package with native library and replay through a local package source"
nice -n 10 cargo build --offline --locked --release -j 2 -p ricemath-pressure-capi
bash csharp/pack.sh
