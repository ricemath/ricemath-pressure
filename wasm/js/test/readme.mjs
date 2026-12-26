// Runs the example of README.md (the section after the `<!-- user-page -->` mark) and compares its output.
import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const dir = join(fileURLToPath(new URL(".", import.meta.url)), "..");
const text = readFileSync(join(dir, "README.md"), "utf8");
if (!text.startsWith("<!-- user-page -->")) throw new Error("README.md: the mark <!-- user-page --> is missing");
const code = /```js\n([\s\S]*?)```/.exec(text)[1];
const expected = /Output of this example[^\n]*\n\n```text\n([\s\S]*?)```/.exec(text)[1];
const index = pathToFileURL(join(dir, "index.js")).href;
const tmp = mkdtempSync(join(tmpdir(), "pressure-readme-"));
const file = join(tmp, "example.mjs");
writeFileSync(file, code.replaceAll('"@ricemath/pressure"', JSON.stringify(index)));
const got = execFileSync("node", [file], { encoding: "utf8" });
if (got !== expected) {
  console.error("README example: output differs\n--- got\n" + got + "--- expected\n" + expected);
  process.exit(1);
}
console.log("README example: output matches");
