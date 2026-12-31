# Complete npm package

`load(source?)` and `init(source?)` accept module bytes, a compiled module, a response,
or a promise of those inputs. With no argument they load `ricemath_pressure.wasm`
next to the wrapper, through Node file reads or browser fetch.

The archive test packs and installs the package offline outside the repository,
checks its complete file list, and compares the bits of a successful calculation
with the generated native Rust reference. Explicit byte loading remains covered.
The workflow test checks that manual dispatch has only a dry run and cannot start
the publishing job, including dispatch against a tag.

Publishing requires the npm trusted publisher to be configured for the repository,
`npm.yml` workflow and `npm` environment. No account or secret is added here.
No numerical formula or calibration changed. Live publishing and a browser session
are outside this task's local checks.
