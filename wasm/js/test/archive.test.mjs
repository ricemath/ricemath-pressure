// Given a built package, installing its archive outside the repository needs no build step.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL("../../../", import.meta.url));
const read = (path) => readFileSync(join(root, path), "utf8");
const metadata = JSON.parse(read("wasm/js/package.json"));

test("Given an npm archive, when installed outside the repo, then load() matches recorded Rust bits", { timeout: 30_000 }, () => {
  const temp = mkdtempSync(join(tmpdir(), "pressure-npm-"));
  const run = (command, args, cwd = temp) => execFileSync(command, args, {
    cwd, encoding: "utf8", timeout: 20_000,
    env: { ...process.env, npm_config_cache: join(temp, "cache"), npm_config_update_notifier: "false" },
  });
  try {
    const [pack] = JSON.parse(run("npm", ["pack", "--offline", "--json", "--ignore-scripts", "--pack-destination", temp], join(root, "wasm/js")));
    const expected = [...metadata.files, "package.json"].sort();
    assert.deepEqual(pack.files.map(({ path }) => path).sort(), expected);
    const archive = join(temp, pack.filename);
    const entries = run("tar", ["-tzf", archive]).trim().split("\n").map((path) => path.replace(/^package\//, "")).sort();
    assert.deepEqual(entries, expected);
    assert.ok(entries.includes("ricemath_pressure.wasm"));
    assert.equal(metadata.private, undefined);
    assert.equal(metadata.publishConfig.access, "public");
    assert.equal(metadata.engines.node, ">=22");
    assert.equal(metadata.version, /^version = "([^"]+)"/m.exec(read("Cargo.toml"))[1]);
    for (const name of ["LICENSE-MIT", "LICENSE-APACHE", "NOTICE"]) {
      assert.equal(read(`wasm/js/${name}`), read(name));
    }
    const recorded = read("target/wasm-expected.tsv").trim().split("\n")
      .map((line) => line.split("\t"))
      .find(([, fn, , status]) => fn === "lame_hoop_stress" && status === "0");
    assert.ok(recorded, "generated Rust reference row");
    const [file, fn, id, , expectedBits] = recorded;
    const row = read(`tests/data/${file}.tsv`).split("\n").map((line) => line.split("\t"))
      .find((cells) => cells[0] === fn && cells[1] === id && cells[2] === "-");
    assert.ok(row, "oracle input row");
    writeFileSync(join(temp, "package.json"), JSON.stringify({ private: true, type: "module" }));
    run("npm", ["install", "--offline", "--no-audit", "--no-fund", "--ignore-scripts", archive]);
    writeFileSync(join(temp, "check.mjs"), `
      import assert from "node:assert/strict";
      import { readFile } from "node:fs/promises";
      import { load, init, lameHoopStress } from "@ricemath/pressure";
      const check = () => {
        const result = lameHoopStress(...${JSON.stringify(row[3].split(";").map(Number))});
        const view = new DataView(new ArrayBuffer(8));
        view.setFloat64(0, result);
        assert.equal(view.getBigUint64(0).toString(16).padStart(16, "0"), ${JSON.stringify(expectedBits)});
      };
      await load(); check();
      const bytes = await readFile(new URL(import.meta.resolve("@ricemath/pressure/ricemath_pressure.wasm")));
      await load(bytes); check();
      await init(bytes); check();
      await init(); check();
      console.log("installed archive: default loading and explicit bytes match Rust bits");
    `);
    assert.match(run(process.execPath, ["check.mjs"]), /match Rust bits/);
  } finally {
    rmSync(temp, { recursive: true, force: true });
  }
});

test("Given manual dispatch on a branch or tag, then the publish job is disabled", () => {
  const text = read(".github/workflows/npm.yml");
  const publish = text.split("\n  publish:\n")[1];
  const expression = /^    if: (.+)$/m.exec(publish)[1];
  // Evaluate the workflow's plain boolean expression for each event and reference kind.
  const enabled = new Function("github", "startsWith", `return (${expression});`);
  for (const [event, type, name, expected] of [
    ["workflow_dispatch", "branch", "main", false],
    ["workflow_dispatch", "tag", `npm-v${metadata.version}`, false],
    ["push", "branch", "main", false],
    ["push", "tag", `v${metadata.version}`, false],
    ["push", "tag", `npm-v${metadata.version}`, true],
  ]) {
    assert.equal(enabled({ event_name: event, ref_type: type, ref_name: name },
      (value, prefix) => value.startsWith(prefix)), expected, `${event}: ${type} ${name}`);
  }
});

test("Given a browser module URL, then load fetches the adjacent wasm and reports HTTP errors", () => {
  execFileSync(process.execPath, ["--experimental-vm-modules", "--input-type=module", "-e", `
    import assert from "node:assert/strict";
    import { readFileSync } from "node:fs";
    import { createContext, SourceTextModule } from "node:vm";
    const [runtimePath, wasmPath] = process.argv.slice(1);
    const bytes = readFileSync(wasmPath);
    let requests = 0;
    const context = createContext({
      URL, WebAssembly, ArrayBuffer, Uint8Array, DataView, TextEncoder, TextDecoder,
      fetch: async (url) => {
        assert.equal(url.href, "https://example.invalid/package/ricemath_pressure.wasm");
        requests += 1;
        return new Response(bytes);
      },
    });
    const runtime = new SourceTextModule(readFileSync(runtimePath, "utf8"), {
      context,
      initializeImportMeta(meta) { meta.url = "https://example.invalid/package/runtime.js"; },
    });
    await runtime.link(() => { throw new Error("browser must not import Node modules"); });
    await runtime.evaluate();
    await runtime.namespace.load();
    assert.equal(requests, 1);
    assert.equal(runtime.namespace.wasm().rm_pressure_wasm_live_blocks(), 0);
    await runtime.namespace.load(Promise.resolve(bytes));
    await runtime.namespace.load(await WebAssembly.compile(bytes));
    await runtime.namespace.load(new Response(bytes));
    assert.equal(requests, 1, "explicit sources must not fetch");
    context.fetch = async () => new Response("", { status: 404 });
    await assert.rejects(runtime.namespace.load(), /module fetch failed \\(404\\)/);
  `, join(root, "wasm/js/runtime.js"), join(root, "wasm/js/ricemath_pressure.wasm")], {
    encoding: "utf8", timeout: 20_000, stdio: ["ignore", "pipe", "pipe"],
  });
});
