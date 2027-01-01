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
test('Replay all native functions and report the actual compared-line count', () => {
    const r = run(table);
    assert.equal(r.status, 0, r.stdout + r.stderr);
    assert.equal(r.stdout, `Compared ${rows.length} lines\n`);
    const counts = new Map();
    for (const row of rows) {
        const fields = row.split('\t');
        counts.set(fields[0], (counts.get(fields[0]) || 0) + 1);
        if (fields[0].endsWith('_batch')) {
            for (const column of fields.slice(2, -2)) {
                if (column) for (const bits of column.split(',')) assert.match(bits, /^[0-9a-f]{16}$/);
            }
        }
        if (fields[0] === 'fraction') for (const n of fields.slice(2, -1)) assert.match(n, /^-?\d+$/);
    }
    for (const [name, count] of counts) {
        if (name === 'fraction' || name === 'batch_kernel' || name.endsWith('_batch')) assert.ok(count >= 3, name);
    }
    assert.equal(counts.size, 14);
});
test('Reject removed, duplicate and changed-bit individual cases', () => {
    reject(rows.slice(1).join('\n') + '\n');
    reject(table + rows[0] + '\n');
    const fields = rows[0].split('\t');
    fields[fields.length - 1] = (BigInt('0x' + fields.at(-1)) ^ 1n).toString(16).padStart(16, '0');
    reject([fields.join('\t'), ...rows.slice(1)].join('\n') + '\n');
});
test('Reject unknown functions, malformed rows, missing functions and wrong reasons', () => {
    reject(table + 'unknown\t0\t0\n');
    reject(table + 'malformed\n');
    reject(rows.filter(row => !row.startsWith('fraction\t')).join('\n') + '\n');
    reject(rows.map(row => row.startsWith('OutOfRange\t') ? row + 'changed' : row).join('\n') + '\n');
});
