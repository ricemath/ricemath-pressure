// Given the five locked-source ports, when inspected, then each is private or explicitly omitted.
import assert from 'node:assert/strict';
import test from 'node:test';
import { readFileSync } from 'node:fs';
test('Given numerical modules, when inspected, then source notices and private implementations or omissions exist', () => {
    for (const name of ['cbrt', 'cos', 'exp2', 'pow', 'exp10']) {
        const source = readFileSync(`blood/pressure/math_${name}.blood`, 'utf8');
        assert.match(source, /libm 0\.2\.16/);
        assert.doesNotMatch(source, /\bpub fn\b/);
        assert.ok(source.includes(`priv fn math_${name}(`) || source.startsWith(`// Not ported: ${name}:`), name);
    }
});
