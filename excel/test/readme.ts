// Runs the examples of excel/README.md: each ```excel line is a formula; the ```text block that follows
// (first line `# output`) must equal the cells of the result, one row per line, cells joined by a tab.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { allFunctions, init } from "../src/index.ts";
import type { Arg } from "../src/runtime.ts";

const root = join(fileURLToPath(new URL(".", import.meta.url)), "..", "..");
const page = readFileSync(join(root, "excel", "README.md"), "utf8");
assert.ok(page.includes("<!-- user-page -->"), "the mark of the user page");
await init(readFileSync(join(root, "wasm", "ricemath_pressure.wasm")));
const fns = allFunctions();
const blocks = [...page.matchAll(/```excel\n=RICEMATH\.PRESSURE\.(\w+)\(([^)]*)\)\n```\n\n```text\n# output\n([\s\S]*?)```/g)];
assert.ok(blocks.length >= 2, "examples: " + blocks.length);
for (const [, name, args, expected] of blocks) {
  const f = fns[name as string] as (...a: Arg[]) => Arg[][];
  const values = (args as string).split(",").map((a) => a.trim()).map((a) => (a.startsWith('"') ? a.slice(1, -1) : Number(a)));
  const got = f(...values).map((r) => r.join("\t")).join("\n") + "\n";
  assert.equal(got, expected, name);
}
process.stdout.write(`readme: ${blocks.length} examples\n`);
