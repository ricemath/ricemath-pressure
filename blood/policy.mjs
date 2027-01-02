// Native-code policy and live-summary checks for the Blood gate.
import { cpSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { relative, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

// Preserve quoted literals while removing line comments and nested block comments.
function tokens(text) {
    const out = [];
    const pattern = /\s+|\/\/[^\n]*|\/\*|"(?:\\.|[^"\\])*"|[A-Za-z_]\w*|./gs;
    for (let match; (match = pattern.exec(text));) {
        const token = match[0];
        if (token === '/*') {
            let depth = 1;
            const comments = /\/\*|\*\//g;
            comments.lastIndex = pattern.lastIndex;
            for (let part; depth && (part = comments.exec(text));) {
                depth += part[0] === '/*' ? 1 : -1;
            }
            if (depth) throw new Error('unterminated block comment');
            pattern.lastIndex = comments.lastIndex;
        } else if (!/^\s|^\/\//.test(token)) out.push(token);
    }
    return out;
}

function files(dir) {
    return readdirSync(dir, { withFileTypes: true }).flatMap(entry => {
        if (entry.name === '.blood') return [];
        const path = resolve(dir, entry.name);
        if (entry.isSymbolicLink()) throw new Error(`${path}: symlinks are not allowed`);
        return entry.isDirectory() ? files(path) : [path];
    });
}

export function checkPolicy(root) {
    const read = name => readFileSync(resolve(root, name), 'utf8');
    const fail = (name, reason) => { throw new Error(`${name}: ${reason}`); };
    const version = read('Cargo.toml').match(/\[package\]([\s\S]*?)(?=\n\[|$)/)?.[1]
        .match(/^version\s*=\s*"([^"]+)"/m)?.[1];
    if (!version) fail('Cargo.toml', 'missing package version');
    const equal = (name, expected) => {
        if (tokens(read(name)).join(' ') !== tokens(expected).join(' ')) {
            fail(name, 'native package contract differs');
        }
    };
    equal('blood/workspace.blood', 'Workspace { members: ["pressure", "check", "example", "bench"], toolchain: "0.0.25" }');
    equal('blood/pressure/package.blood', `Package { name: "ricemath_pressure", version: "${version}", caps: [] }`);
    equal('blood/bench/package.blood', 'Package { name: "bench" deps: [Dep { name: "ricemath_pressure" }] caps: [] }');
    const ignored = read('.gitignore').split(/\r?\n/);
    for (const pattern of ['blood/.blood/', 'blood/*/.blood/']) {
        if (!ignored.includes(pattern)) fail('.gitignore', `missing ${pattern}`);
    }
    const math = /\b(?:exp|exp2|expm1|ln|log1p|log2|log10|pow|sin|cos|sin_cos|tan|asin|acos|atan|atan2|sinh|cosh|tanh|cbrt|hypot|erf|erfc)\s*\(/;
    let count = 0;
    for (const path of files(resolve(root, 'blood'))) {
        const name = relative(root, path).replaceAll('\\', '/');
        if (/\.(?:c|h|cc|cpp|cxx|hpp|rs|a|o|so|dylib|dll|lib)(?:\.|$)/i.test(name)) {
            fail(name, 'C or Rust linkage is not allowed');
        }
        if (!name.endsWith('.blood')) continue;
        let source;
        try { source = tokens(readFileSync(path, 'utf8')); }
        catch (error) { fail(name, error.message); }
        const code = source.map(token => token.startsWith('"') ? '""' : token).join(' ');
        if (/\bextern\b/.test(code)) fail(name, 'extern is not allowed');
        if (/\bffi\s*:/.test(code)) fail(name, 'ffi is not allowed');
        if (name.startsWith('blood/pressure/')) {
            if (math.test(code)) fail(name, 'standard-library transcendental call is not allowed');
            if (!name.endsWith('_tests.blood') && /\bstd\s*\.\s*sys\s*\./.test(code)) {
                fail(name, 'system access is not allowed in the library');
            }
        }
        count += source.filter((token, i) => token === 'test' && source[i + 1]?.startsWith('"')).length;
    }
    if (!count) fail('blood/', 'no native source tests');
    return count;
}

export function validateSummary(output, count) {
    const lines = output.split(/\r?\n/).filter(line => /\b(?:picked|executed|passed)=/.test(line));
    const bad = () => { throw new Error('Blood tests: missing, invalid or cached summary'); };
    if (!Number.isSafeInteger(count) || count <= 0 || lines.length !== 1) bad();
    const line = lines[0];
    for (const key of ['picked', 'executed', 'passed', 'failed', 'skipped', 'refused']) {
        const values = [...line.matchAll(new RegExp(`\\b${key}=(\\S+)`, 'g'))];
        const want = ['picked', 'executed', 'passed'].includes(key) ? count : 0;
        if (values.length !== 1 || values[0][1] !== String(want)) bad();
    }
    if (/\bcached=/.test(output) && [...output.matchAll(/\bcached=(\S+)/g)].some(m => m[1] !== '0')) bad();
}

export function checkExample(root, output) {
    const page = readFileSync(resolve(root, 'blood/README.md'), 'utf8');
    const idx = page.indexOf('\n## Example\n');
    if (idx < 0) throw new Error('blood/README.md: missing ## Example section');
    const section = page.slice(idx);
    const code = section.match(/```blood\n([\s\S]*?)```/);
    const want = section.match(/```text\n([\s\S]*?)```/);
    if (!code || !want) throw new Error('blood/README.md: missing example code or output block');
    const main = readFileSync(resolve(root, 'blood/example/main.blood'), 'utf8');
    if (code[1] !== main) throw new Error('blood/README.md: example code differs from blood/example/main.blood');
    if (want[1] !== output) throw new Error('blood/README.md: example output differs from blood/example output');
}

export function checkCoverage(root) {
    const srcFns = new Set();
    for (const entry of readdirSync(resolve(root, 'src'))) {
        if (!entry.endsWith('.rs')) continue;
        const text = readFileSync(resolve(root, 'src', entry), 'utf8').replace(/\/\/[^\n]*/g, '');
        for (const m of text.matchAll(/\bpub\s+(?:const\s+)?fn\s+(\w+)\s*[<(]/g)) srcFns.add(m[1]);
        if (entry === 'cylinder.rs') {
            for (const m of text.matchAll(/\bsingle_forms!\(\s*(\w+)\s*,\s*(\w+)\s*,/g)) {
                srcFns.add(m[1]);
                srcFns.add(m[2]);
            }
        } else if (entry === 'thickness.rs' || entry === 'piping.rs') {
            for (const m of text.matchAll(/\b(?:single|multi)_forms!\(\s*(\w+)\s*,\s*(\w+)\s*,\s*(\w+)\s*,/g)) {
                srcFns.add(m[1]);
                srcFns.add(m[2]);
                srcFns.add(m[3]);
            }
        }
    }
    const bloodFns = new Set();
    const notPorted = new Set();
    for (const entry of readdirSync(resolve(root, 'blood/pressure'))) {
        if (!entry.endsWith('.blood') || entry.endsWith('_tests.blood') || entry === 'package.blood') continue;
        const text = readFileSync(resolve(root, 'blood/pressure', entry), 'utf8');
        for (const m of text.matchAll(/^\s*pub fn ([A-Za-z_][\w.]*)\(/gm)) {
            bloodFns.add(m[1]);
            if (m[1].includes('.')) bloodFns.add(m[1].split('.').at(-1));
        }
        for (const m of text.matchAll(/^\s*\/\/\s*Not ported:\s*(\w+)\b/gm)) notPorted.add(m[1]);
    }
    const page = readFileSync(resolve(root, 'blood/README.md'), 'utf8');
    const line = page.split(/\r?\n/).find(l => l.startsWith('Not in this language:'));
    if (!line) throw new Error('blood/README.md: missing Not in this language: line');
    const listed = new Set([...line.matchAll(/`(\w+)`/g)].map(m => m[1]));
    const missing = [...srcFns].filter(name => !bloodFns.has(name) && !listed.has(name)).sort();
    if (missing.length) {
        throw new Error(`blood/README.md: src/ public functions missing from blood/pressure/ and Not in this language: ${missing.join(', ')}`);
    }
    const missingNotPorted = [...notPorted].filter(name => !listed.has(name)).sort();
    if (missingNotPorted.length) {
        throw new Error(`blood/README.md: // Not ported: names missing from Not in this language: ${missingNotPorted.join(', ')}`);
    }
    return { srcCount: srcFns.size, bloodCount: bloodFns.size, listedCount: listed.size };
}

function freshWork(root) {
    const work = resolve(root, 'target/blood/work');
    rmSync(work, { recursive: true, force: true });
    cpSync(resolve(root, 'blood'), work, {
        recursive: true, filter: path => !path.split('/').includes('.blood'),
    });
    // Compile the private numerical source in the replay program's namespace too.
    // Only the namespace changes; library visibility and arithmetic stay intact.
    for (const name of readdirSync(resolve(root, 'blood/pressure'))) {
        if (!/^math_.*\.blood$/.test(name) || name.endsWith('_tests.blood')) continue;
        const source = readFileSync(resolve(root, 'blood/pressure', name), 'utf8');
        writeFileSync(resolve(work, 'check', name), source.replace(
            'namespace ricemath_pressure.math_kernels', 'namespace check'));
    }
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
    try {
        const root = process.cwd();
        const action = process.argv[2];
        if (action === 'prepare') {
            checkPolicy(root);
            rmSync(resolve(root, 'target/blood'), { recursive: true, force: true });
            mkdirSync(resolve(root, 'target/blood'), { recursive: true });
        } else if (action === 'work') freshWork(root);
        else if (action === 'summary') validateSummary(readFileSync(0, 'utf8'), checkPolicy(root));
        else if (action === 'example') {
            checkExample(root, readFileSync(0, 'utf8'));
            console.log('Blood example: ok, code and output match blood/README.md');
        } else if (action === 'coverage') {
            const info = checkCoverage(root);
            console.log(`Blood coverage: ok, ${info.srcCount} Rust public functions accounted for`);
        } else if (action === 'check') console.log(`Blood policy: ok, ${checkPolicy(root)} source tests`);
        else throw new Error('expected prepare, work, summary, example, coverage or check');
    } catch (error) {
        console.error(`ERROR: ${error.message}`);
        process.exitCode = 1;
    }
}
