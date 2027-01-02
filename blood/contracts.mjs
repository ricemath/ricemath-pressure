// Static acceptance checks for the native Blood foundation.
import assert from 'node:assert/strict';
import test from 'node:test';
import { readFileSync, readdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

const root = fileURLToPath(new URL('../', import.meta.url));
const read = name => readFileSync(root + name, 'utf8');
const code = text => text.replace(/\/\/[^\n]*/g, '');
test('Given the POSIX gate shell, when its tool-check fragment is sourced, then it passes', () => {
    // The merge host's POSIX shell can lack pipefail even when the local shell accepts it.
    assert.doesNotMatch(read('tools/gate.d/64-language-gate-tools.sh'), /\bset\s+[^\n]*\bpipefail\b/);
    const result = spawnSync('sh', ['-c', 'set -eu; (. ./tools/gate.d/64-language-gate-tools.sh)'], {
        cwd: root, encoding: 'utf8', timeout: 10000,
    });
    assert.ifError(result.error);
    assert.equal(result.status, 0, result.stdout + result.stderr);
    assert.equal(result.stdout, 'Language gate missing-tool checks: ok\n');
});
test('Workspace and package contracts', () => {
    const workspace = read('blood/workspace.blood');
    assert.match(workspace, /members:\s*\["pressure",\s*"check",\s*"example",\s*"bench"\]/);
    assert.match(workspace, /toolchain:\s*"0\.0\.25"/);
    const library = read('blood/pressure/package.blood');
    assert.match(library, /name:\s*"ricemath_pressure"/);
    assert.match(library, /version:\s*"0\.1\.0"/);
    assert.match(library, /caps:\s*\[\]/);
    assert.doesNotMatch(library, /\b(?:deps|ffi)\s*:/);
    const consumer = read('blood/check/package.blood');
    assert.match(consumer, /entry:\s*"check\.main"/);
    assert.match(consumer, /deps:\s*\[Dep\s*\{\s*name:\s*"ricemath_pressure"\s*\}\]/);
    assert.match(consumer, /caps:\s*\[\.Env,\s*\.Fs,\s*\.Stdio\]/);
    assert.doesNotMatch(consumer, /\bffi\s*:/);
    const example = read('blood/example/package.blood');
    assert.match(example, /entry:\s*"example\.main"/);
    assert.match(example, /deps:\s*\[Dep\s*\{\s*name:\s*"ricemath_pressure"\s*\}\]/);
    assert.match(example, /caps:\s*\[\.Stdio\]/);
    assert.doesNotMatch(example, /\bffi\s*:/);
    const bench = read('blood/bench/package.blood');
    assert.match(bench, /name:\s*"bench"/);
    assert.match(bench, /deps:\s*\[Dep\s*\{\s*name:\s*"ricemath_pressure"\s*\}\]/);
    assert.match(bench, /caps:\s*\[\]/);
    assert.doesNotMatch(bench, /\bffi\s*:/);
    assert.ok(read('.gitignore').includes('blood/.blood/'));
    assert.ok(read('.gitignore').includes('blood/*/.blood/'));
});

test('Native module interfaces', () => {
    for (const module of ['exact', 'batch']) {
        const rust = read(`src/${module}.rs`);
        const blood = read(`blood/pressure/${module}.blood`);
        const signatures = [...rust.matchAll(/pub (?:const )?fn (\w+)\(\s*([^)]*)\)/gs)];
        for (const [, name, args] of signatures) {
            const match = blood.match(new RegExp(`pub fn ${name}\\(([^)]*)\\)`));
            assert.ok(match, name);
            const names = text => [...text.matchAll(/\b(\w+)\s*:/g)].map(m => m[1]);
            assert.deepEqual(names(match[1]), names(args), name);
            // The foundation has no precision-generic Rust entry points.
            const parameters = [...match[1].matchAll(/\b(\w+)\s*:\s*(\[f64\]|i64)/g)];
            assert.deepEqual(parameters.map(m => m[1]), names(args), name);
            if (name.endsWith('_batch')) {
                assert.match(blood, new RegExp(`pub fn ${name}\\([^)]*\\) -> Option<ElementError> fails \\{ BatchError \\}`));
                const body = blood.split(`pub fn ${name}(`)[1].split('pub fn ')[0];
                const lengths = [...body.matchAll(/check_len\("(\w+)"/g)].map(m => m[1]);
                assert.deepEqual(lengths, names(args).filter(n => n !== 'out'), name);
            }
        }
        assert.equal(signatures.length, module === 'exact' ? 1 : 9);
    }
    for (const variant of ['OutOfRange', 'NotFinite', 'BadSetting']) {
        assert.ok(read('blood/pressure/error.blood').includes(variant));
    }
});

test('Native Blood only', () => {
    const forbiddenMath = /\.(?:exp|exp2|expm1|ln|log1p|log2|log10|pow|sin|cos|sin_cos|tan|asin|acos|atan|atan2|sinh|cosh|tanh|cbrt|hypot|erf|erfc)\s*\(/;
    for (const folder of ['pressure', 'check', 'example', 'bench']) {
        for (const name of readdirSync(root + `blood/${folder}`)) {
            if (!name.endsWith('.blood')) continue;
            const text = code(read(`blood/${folder}/${name}`));
            assert.doesNotMatch(text, /\bextern\b|\bffi\s*:/, name);
            if (name === 'package.blood') continue;
            const expectedNs = folder === 'pressure' ? 'ricemath_pressure' : folder;
            assert.ok(text.trimStart().startsWith(`namespace ${expectedNs}`), name);
            if (folder === 'pressure') {
                assert.doesNotMatch(text, forbiddenMath, name);
                if (!name.endsWith('_tests.blood')) assert.doesNotMatch(text, /std\.sys\./, name);
            }
        }
    }
});

test('Compiler fault record', () => {
    const reports = read('blood/COMPILER-BUGS.md');
    assert.ok(reports.startsWith('# Blood compiler and tool reports\n'));
    assert.equal((reports.match(/^For Blood developers:/gm) || []).length, 2);
    assert.doesNotMatch(reports, /<!-- user-page -->/);
    for (const part of ['source', 'package.blood', 'commands', 'blood --version', 'OS version',
        'architecture', 'Expected output', 'actual output', 'Workaround', 'experiments', 'sizes']) {
        assert.ok(reports.includes(part), part);
    }
});

// Coverage inventory complements the actual clean native test run in test.sh.
test('Native module cases', () => {
    const tests = readdirSync(root + 'blood/pressure')
        .filter(name => name.endsWith('_tests.blood'))
        .map(name => read(`blood/pressure/${name}`)).join('\n');
    for (const module of ['exact', 'batch']) {
        const rust = read(`src/${module}.rs`);
        for (const [, name] of rust.matchAll(/pub (?:const )?fn (\w+)\(/g)) {
            assert.match(tests, new RegExp(`\\b${name}\\(`), name);
        }
    }
    assert.match(tests, /sqrt libm bit replay including subnormals and exponent edges/);
    assert.match(read('blood/check/main_tests.blood'), /workspace consumer calls the foundation/);
});

test('Package guardrails', () => {
    // The focused runner must fail promptly instead of hanging on a new test.
    const runner = read('blood/test.sh');
    assert.ok(runner.startsWith('#!/usr/bin/env bash\n'));
    assert.match(runner, /timeout 60s/);
    assert.match(runner, /ignore_patterns\('\.blood'\)/);
    assert.match(runner, /BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood/);
    assert.doesNotMatch(runner, /(?:^|\n)\s*(?:sh |bash )?tools\/gate\.sh/);
});
