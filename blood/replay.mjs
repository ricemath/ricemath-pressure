// Given a fresh Rust table and a native Blood executable, exercise replay and corruption.
import assert from 'node:assert/strict';
import test from 'node:test';
import { readFileSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { resolve } from 'node:path';

const table = readFileSync('target/blood/table.tsv', 'utf8');
const rows = table.trimEnd().split('\n');
const binary = resolve('target/blood/replay');
const prefix = 'ERROR: the Blood functions and the table';
function run(text) {
    const path = resolve('target/blood/corrupted.tsv');
    writeFileSync(path, text);
    const r = spawnSync(binary, [path], { encoding: 'utf8', timeout: 10000 });
    assert.ifError(r.error);
    return r;
}
function reject(text) {
    const r = run(text);
    assert.notEqual(r.status, 0, r.stdout + r.stderr);
    assert.ok(r.stdout.split('\n').some(line => line.startsWith(prefix)), r.stdout + r.stderr);
    assert.doesNotMatch(r.stdout, /Compared/);
}
test('Given Rust fixtures and APIs, when a fresh table is generated, then every function and error is covered', () => {
    const counts = new Map();
    for (const row of rows) {
        const fields = row.split('\t');
        counts.set(fields[0], (counts.get(fields[0]) || 0) + 1);
    }
    const functions = ['exact', 'batch'].flatMap(module =>
        [...readFileSync(`src/${module}.rs`, 'utf8').matchAll(/pub (?:const )?fn (\w+)\(/g)]
            .map(match => match[1]));
    for (const name of functions) assert.ok(counts.get(name) >= 3, name);
    const errors = ['error', 'batch'].flatMap(module => {
        const source = readFileSync(`src/${module}.rs`, 'utf8');
        const declaration = source.match(/pub enum (?:Batch)?Error \{([\s\S]*?)\n\}/)[1];
        return [...declaration.matchAll(/^    (\w+) \{/gm)].map(match => match[1]);
    });
    for (const name of errors) assert.equal(counts.get(name), 1, name);
    for (const name of ["k_cos", "k_sin", "k_tan", "rem_pio2_large", "rem_pio2",
        "cbrt", "cos", "sin", "tan", "exp2", "pow", "exp10", "log", "log10"]) {
        assert.ok(counts.get(name) >= 2000, `${name}: ${counts.get(name)} rows`);
        const inputs = rows.filter(row => row.startsWith(name + '\t')).map(row => {
            const fields = row.split('\t');
            // Ignore case IDs and every computed output when counting distinct inputs.
            return fields.slice(2, name === 'rem_pio2_large' ? 4 : 3).join('\t');
        });
        assert.ok(new Set(inputs).size >= 2000, `${name}: distinct input coverage`);
    }
    for (const name of ['Measured_new', 'Measured_exact', 'Measured_value', 'Measured_std_dev', 'linear_from_log10', 'log10_from_linear', 'pipe_pressure_thickness', 'pipe_pressure_thickness_simple', 'pipe_pressure_from_thickness', 'pipe_thickness_with_allowances', 'pipe_order_thickness', 'pipe_bending_stress', 'pipe_torsion_stress', 'pipe_displacement_stress', 'pipe_sustained_stress', 'pipe_sustained_check', 'saddle_bending_moments', 'saddle_longitudinal_stress', 'saddle_shear_stress', 'cylinder_thickness_hoop', 'cylinder_pressure_hoop', 'cylinder_thickness_axial', 'cylinder_pressure_axial', 'sphere_thickness', 'sphere_pressure', 'ellipsoidal_head_stresses', 'ellipsoidal_head_thickness', 'ellipsoidal_head_pressure', 'conical_shell_stresses', 'conical_shell_thickness', 'conical_shell_pressure', 'flat_circular_cover_thickness', 'flat_circular_cover_pressure', 'opening_area_balance', 'flange_bolt_loads', 'apply_yaml', 'apply_env_text', 'apply_env_var', 'from_yaml', 'yaml', 'fingerprint', 'Constants_by_key', 'Settings_info', 'Settings_get', 'Settings_set', 'Settings_set_fraction', 'Settings_set_named', 'Settings_validate', 'named_set_value', 'external_collapse_long', 'external_collapse_finite', 'external_collapse', 'external_strain_factor', 'largest_unsupported_length', 'autofrettage_pressure', 'full_yield_pressure', 'autofrettage_residual_stresses', 'thick_cylinder_thermal_stress']) assert.ok(counts.get(name) >= 3, name);
    assert.equal(counts.size, functions.length + errors.length + 14 + 6 + 13 + 16 + 6 + 17);
    const pairs = new Set(rows.filter(row => row.startsWith('fraction\t'))
        .map(row => row.split('\t').slice(2, 4).join('\t')));
    const fixtures = readFileSync('tests/fixtures/exact_numbers.tsv', 'utf8').trimEnd().split('\n').slice(1);
    for (const fixture of fixtures) {
        const [, num, den] = fixture.split('\t');
        if (num !== '-') assert.ok(pairs.has(`${num}\t${den}`), fixture);
    }
    assert.doesNotMatch(readFileSync('examples/blood_table.rs', 'utf8'), /\b(?:std::fs|read_to_string|include_str!|include_bytes!)\b/);
});
test('Given integer and float lists, when encoded, then their widths and element order are lossless', () => {
    const float = bits => {
        assert.match(bits, /^[0-9a-f]{16}$/);
        const buffer = Buffer.from(bits, 'hex');
        assert.equal(buffer.readBigUInt64BE().toString(16).padStart(16, '0'), bits);
    };
    for (const row of rows) {
        const fields = row.split('\t');
        assert.match(fields[1], /^\d+$/);
        if (fields[0].endsWith('_batch')) {
            assert.match(fields.at(-2), /^\d+$/);
            for (const column of fields.slice(2, -2)) {
                if (column) for (const bits of column.split(',')) float(bits);
            }
            const [output] = fields.at(-1).split('|');
            const values = output ? output.split(',') : [];
            assert.equal(values.length, Number(fields.at(-2)));
            for (const bits of values) float(bits);
        }
        if (fields[0] === 'fraction') {
            for (const n of fields.slice(2, -1)) assert.equal(BigInt(n).toString(), n);
            if (fields.at(-1) !== 'None') float(fields.at(-1));
        }
    }
    // These initial Rust APIs have no f32 forms; native decode_list tests verify order and bits.
    for (const module of ['exact', 'batch']) assert.doesNotMatch(readFileSync(`src/${module}.rs`, 'utf8'), /\bf32\b/);
});
test('Given a fresh Rust table, when replayed natively, then every result and reason matches with the actual count', () => {
    const r = run(table);
    assert.equal(r.status, 0, r.stdout + r.stderr);
    assert.equal(r.stdout, `Compared ${rows.length} lines\n`);
});
test('Given removed, duplicate or changed-bit cases, when replayed, then each corruption fails despite remaining cases', () => {
    const first = new Map();
    rows.forEach((row, index) => {
        const name = row.split('\t')[0];
        if (!first.has(name)) first.set(name, index);
    });
    for (const [name, index] of first) {
        if (['OutOfRange', 'NotFinite', 'BadSetting', 'LengthMismatch'].includes(name)) continue;
        reject(rows.filter((_, i) => i !== index).join('\n') + '\n');
        reject(table + rows[index] + '\n');
        if (name === 'batch_kernel') continue;
        const fields = rows[index].split('\t');
        const result = fields.at(-1);
        // An error name has no leading bits: change its text instead.
        fields[fields.length - 1] = /^[0-9a-f]{16}/.test(result)
            ? (BigInt('0x' + result.slice(0, 16)) ^ 1n).toString(16).padStart(16, '0') + result.slice(16)
            : result + 'x';
        reject(rows.map((row, i) => i === index ? fields.join('\t') : row).join('\n') + '\n');
    }
});
test('Given unknown functions, malformed rows, missing functions or wrong reasons, when replayed, then validation fails', () => {
    reject(table + 'unknown\t0\t0\n');
    reject(table + 'malformed\n');
    reject(table + 'fraction\t0\t1\n');
    for (const name of new Set(rows.map(row => row.split('\t')[0]))) {
        reject(rows.filter(row => !row.startsWith(name + '\t')).join('\n') + '\n');
    }
    for (const name of ['OutOfRange', 'NotFinite', 'BadSetting', 'LengthMismatch']) {
        reject(rows.map(row => row.startsWith(name + '\t') ? row + 'changed' : row).join('\n') + '\n');
    }
});
