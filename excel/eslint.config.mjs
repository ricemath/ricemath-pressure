// ESLint setup. typescript-eslint is loaded from the folder of the JavaScript tools (a plain import does not find it).
import { createRequire } from "node:module";
import { homedir } from "node:os";
import { join } from "node:path";

const tools = process.env.RICEMATH_JS_TOOLS ?? join(homedir(), ".local", "share", "ricemath-js-tools");
const tseslint = createRequire(join(tools, "package.json"))("typescript-eslint");

export default tseslint.config(
  { files: ["src/**/*.ts", "generated/**/*.ts", "test/**/*.ts"] },
  ...tseslint.configs.strict,
  { rules: { "@typescript-eslint/no-explicit-any": "error", "no-console": "error" } },
);
