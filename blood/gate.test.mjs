// Integration acceptance checks use temporary copies, never the compiler store.
import assert from 'node:assert/strict';
import test from 'node:test';
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { spawnSync } from 'node:child_process';
import { checkPolicy, validateSummary } from './policy.mjs';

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
            ['blood/pressure/exact.blood', text => text + '\nextern fn bad()\n'],
            ['blood/check/main.blood', text => text + '\nextern service Bad\n'],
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
