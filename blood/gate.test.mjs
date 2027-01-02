// Integration acceptance checks use temporary copies, never the compiler store.
import assert from 'node:assert/strict';
import test from 'node:test';
import { cpSync, existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { spawnSync } from 'node:child_process';
import { checkCoverage, checkExample, checkPolicy, validateSummary } from './policy.mjs';

const root = resolve(import.meta.dirname, '..');
const read = name => readFileSync(resolve(root, name), 'utf8');

test('Given native packages, when policy runs, then the head passes', () => {
    assert.ok(checkPolicy(root) > 0);
});

test('Given invalid packages or sources, when checked, then each offending file is named', () => {
    mkdirSync(resolve(root, 'target/blood'), { recursive: true });
    const dir = mkdtempSync(resolve(root, 'target/blood/policy-'));
    try {
        cpSync(resolve(root, 'blood'), resolve(dir, 'blood'), {
            recursive: true, filter: path => !path.split('/').includes('.blood'),
        });
        for (const name of ['Cargo.toml', '.gitignore']) cpSync(resolve(root, name), resolve(dir, name));
        const cases = [
            ['blood/workspace.blood', text => text.replace(/, toolchain:[^}]+/, '')],
            ['blood/workspace.blood', text => text.replace('0.0.25', '0.0.24')],
            ['blood/pressure/package.blood', text => text.replace('0.1.0', '9.0.0')],
            ['blood/pressure/package.blood', text => text.replace('caps: []', '')],
            ['blood/pressure/package.blood', text => text.replace('caps: []', 'caps: [.Fs]')],
            ['blood/pressure/package.blood', text => text.replace('caps: []', 'caps: [], deps: []')],
            ['blood/pressure/package.blood', text => text.replace('caps: []', 'caps: [], test_deps: []')],
            ['blood/check/package.blood', text => text + '\nffi: []\n'],
            ['blood/example/package.blood', text => text + '\nffi: []\n'],
            ['blood/bench/package.blood', text => text + '\nffi: []\n'],
            ['blood/bench/package.blood', text => text.replace('caps: []', 'caps: [.Stdio]')],
            ['blood/pressure/exact.blood', text => text + '\nextern fn bad()\n'],
            ['blood/check/main.blood', text => text + '\nextern service Bad\n'],
            ['blood/example/main.blood', text => text + '\nextern fn bad()\n'],
            ['blood/bench/bench.blood', text => text + '\nextern fn bad()\n'],
            ['blood/pressure/exact.blood', text => text + '\nstd.sys.Fs.read_text("x")\n'],
            ['blood/pressure/exact_tests.blood', text => text + '\nstd.f64.sin(0)\n'],
            ['blood/pressure/exact.blood', text => text + '\nexp(0)\n'],
            ['.gitignore', text => text.replace('blood/*/.blood/', '')],
        ];
        for (const name of 'exp exp2 expm1 ln log1p log2 log10 pow sin cos sin_cos tan asin acos atan atan2 sinh cosh tanh cbrt hypot erf erfc'.split(' ')) {
            cases.push(['blood/pressure/exact.blood', text => text + `\nstd.f64.${name}(0)\n`]);
        }
        for (const [name, mutate] of cases) {
            const path = resolve(dir, name);
            const original = readFileSync(path, 'utf8');
            writeFileSync(path, mutate(original));
            assert.throws(() => checkPolicy(dir), error => error.message.includes(name), name);
            writeFileSync(path, original);
        }
        for (const extension of ['c', 'h', 'rs', 'a', 'o', 'so', 'dylib', 'dll', 'lib']) {
            const native = resolve(dir, `blood/check/link.${extension}`);
            writeFileSync(native, 'native linkage must fail\n');
            assert.throws(() => checkPolicy(dir), /C or Rust linkage is not allowed/);
            rmSync(native);
        }
        const path = resolve(dir, 'blood/pressure/exact.blood');
        writeFileSync(path, readFileSync(path, 'utf8') + '\n/* extern fn bad(); /* std.sys.Fs */ exp(0) */\n// std.f64.sin(0)\n');
        assert.ok(checkPolicy(dir) > 0);
        mkdirSync(resolve(dir, 'blood/pressure/.blood'), { recursive: true });
        writeFileSync(resolve(dir, 'blood/pressure/.blood/source-store'), 'must not copy');
        for (let run = 0; run < 2; run++) {
            const copy = spawnSync(process.execPath, [resolve(root, 'blood/policy.mjs'), 'work'], { cwd: dir, encoding: 'utf8', timeout: 10000 });
            assert.equal(copy.status, 0, copy.stdout + copy.stderr);
            assert.ok(!existsSync(resolve(dir, 'target/blood/work/pressure/.blood')));
            mkdirSync(resolve(dir, 'target/blood/work/pressure/.blood'), { recursive: true });
        }
    } finally {
        rmSync(dir, { recursive: true, force: true });
    }
});

test('Given live test output, when validated, then only a complete uncached summary passes', () => {
    const count = checkPolicy(root);
    const summary = `picked=${count} executed=${count} passed=${count} failed=0 skipped=0 refused=0`;
    validateSummary(summary, count);
    for (const output of ['', `executed=0 cached=${count}`, summary.replace('failed=0', 'failed=1'),
        summary.replace('skipped=0', 'skipped=1'), summary.replace('refused=0', 'refused=1'),
        summary.replace(`picked=${count}`, `picked=${count + 1}`),
        summary.replace(`executed=${count}`, 'executed=0'),
        summary.replace(`passed=${count}`, 'passed=0'), summary + '\n' + summary,
        summary.replace('refused=0', 'refused=0x'), summary + ' cached=1']) {
        assert.throws(() => validateSummary(output, count), output);
    }
    assert.throws(() => validateSummary(summary, 0));
});

test('Given no Blood on PATH, when the gate starts, then only the missing-tool error is printed', () => {
    const result = spawnSync('/bin/dash', ['-c',
        'step() { :; }; PATH=/nonexistent; . ./tools/gate.d/65-blood.sh'],
        { cwd: root, encoding: 'utf8', timeout: 1000 });
    assert.ifError(result.error);
    assert.equal(result.status, 1);
    assert.equal(result.stdout, 'ERROR: the tool blood is missing\n');
});

test('Given the joined gate, when inspected, then Blood follows languages and precedes final checks', () => {
    const gate = read('tools/gate.sh');
    const part = read('tools/gate.d/65-blood.sh');
    assert.ok(gate.startsWith('#!/bin/sh\n'));
    assert.match(part, /^step "Blood /);
    const syntax = spawnSync('dash', ['-n'], { input: part, encoding: 'utf8' });
    assert.equal(syntax.status, 0, syntax.stderr);
    assert.ok(gate.indexOf('step "Visual Basic:') < gate.indexOf('for part in tools/gate.d/'));
    assert.match(read('tools/gate_scope.py'), /"blood": \(r"Blood", \("blood\/",\), \("blood",\)\),/);
});

test('Given blood/README.md and blood/example, when checked, then code and output drift fail', () => {
    const page = read('blood/README.md');
    const want = page.slice(page.indexOf('\n## Example\n')).match(/```text\n([\s\S]*?)```/)[1];
    checkExample(root, want);
    assert.throws(() => checkExample(root, want + 'extra\n'), /example output differs/);
    mkdirSync(resolve(root, 'target/blood'), { recursive: true });
    const dir = mkdtempSync(resolve(root, 'target/blood/example-'));
    try {
        cpSync(resolve(root, 'blood/README.md'), resolve(dir, 'blood/README.md'));
        cpSync(resolve(root, 'blood/example/main.blood'), resolve(dir, 'blood/example/main.blood'));
        checkExample(dir, want);
        writeFileSync(resolve(dir, 'blood/example/main.blood'), read('blood/example/main.blood') + '// drift\n');
        assert.throws(() => checkExample(dir, want), /example code differs/);
    } finally {
        rmSync(dir, { recursive: true, force: true });
    }
});

test('Given src/ and blood/pressure/, when coverage is checked, then an unlisted Rust function fails and is named', () => {
    const info = checkCoverage(root);
    assert.ok(info.srcCount > 0);
    mkdirSync(resolve(root, 'target/blood'), { recursive: true });
    const dir = mkdtempSync(resolve(root, 'target/blood/coverage-'));
    try {
        cpSync(resolve(root, 'src'), resolve(dir, 'src'), { recursive: true });
        cpSync(resolve(root, 'blood/pressure'), resolve(dir, 'blood/pressure'), {
            recursive: true, filter: path => !path.split('/').includes('.blood'),
        });
        cpSync(resolve(root, 'blood/README.md'), resolve(dir, 'blood/README.md'));
        checkCoverage(dir);
        const exactRs = resolve(dir, 'src/exact.rs');
        writeFileSync(exactRs, readFileSync(exactRs, 'utf8') + '\npub fn unlisted_probe_fn() -> f64 { 0.0 }\n');
        assert.throws(() => checkCoverage(dir), /unlisted_probe_fn/);
    } finally {
        rmSync(dir, { recursive: true, force: true });
    }
});

test('Given blood/bench and blood/PERFORMANCE.md, when inspected, then 40 benchmarks and all omitted functions are accounted for', () => {
    const bench = read('blood/bench/bench.blood');
    const matches = [...bench.matchAll(/^pub fn bench_([A-Za-z0-9_]+)\(mut b: std\.perf\.Bencher\) -> u64 \{/gm)];
    assert.equal(matches.length, 40);
    const benched = new Set(matches.map(m => m[1]));
    assert.equal(benched.size, 40);
    const perf = read('blood/PERFORMANCE.md');
    assert.doesNotMatch(perf, /<!-- user-page -->/);
    assert.match(perf, /blood 0\.0\.25/);
    assert.match(perf, /perf_event_paranoid/);
    assert.match(perf, /## Measured hotspots/);
    for (const entry of readdirSync(resolve(root, 'blood/pressure'))) {
        if (!entry.endsWith('.blood') || entry.endsWith('_tests.blood') || entry === 'package.blood') continue;
        const text = read(`blood/pressure/${entry}`);
        for (const m of text.matchAll(/^\s*pub\s+fn\s+([A-Za-z_][\w.]*)\s*\(/gm)) {
            const name = m[1];
            if (!benched.has(name)) {
                assert.ok(perf.includes(`\`${name}\``), `blood/PERFORMANCE.md missing omitted function ${name}`);
            }
        }
    }
    const gatePart = read('tools/gate.d/65-blood.sh');
    assert.match(gatePart, /\bblood check\b/);
    assert.doesNotMatch(gatePart, /\bblood bench\b/);
});
