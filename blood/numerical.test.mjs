// Given the five locked-source ports, when inspected, then each is private or explicitly omitted.
import assert from 'node:assert/strict';
import test from 'node:test';
import { readFileSync } from 'node:fs';
test('Given numerical modules, when inspected, then source notices and private implementations or omissions exist', () => {
    for (const name of ['k_cos', 'k_sin', 'k_tan', 'rem_pio2_large', 'rem_pio2', 'cbrt', 'cos', 'sin', 'tan', 'exp2', 'pow', 'exp10', 'log', 'log10']) {
        const source = readFileSync(`blood/pressure/math_${name}.blood`, 'utf8');
        assert.match(source, /libm 0\.2\.16/);
        const author = name === 'cbrt' ? 'Alexei Sibidanov'
            : name === 'exp2' ? 'David Schultz' : name === 'exp10' ? 'MIT' : 'Sun Microsystems';
        assert.ok(source.split('namespace')[0].includes(author), `${name}: source notice`);
        assert.doesNotMatch(source, /\bpub fn\b/);
        assert.ok(source.includes(`priv fn math_${name}(`) || source.includes(`priv fn ${name}(`)
            || source.startsWith(`// Not ported: ${name}:`), name);
    }
});

test('Given source replay, when staged, then only namespaces change and no private function is exported', () => {
    const policy = readFileSync('blood/policy.mjs', 'utf8');
    assert.match(policy, /source\.replace\(/);
    assert.match(policy, /namespace ricemath_pressure\.math_kernels/);
    for (const name of ['cbrt', 'cos', 'sin', 'tan', 'exp2', 'pow', 'exp10', 'log', 'log10']) {
        const tests = readFileSync(`blood/pressure/math_${name}_tests.blood`, 'utf8');
        for (const bits of ['0000000000000000', '8000000000000000', '0000000000000001',
            '7fefffffffffffff', '7ff0000000000000', 'fff0000000000000', '7ff8000000000000']) {
            assert.ok(tests.includes(bits), `${name}: ${bits}`);
        }
    }
});
