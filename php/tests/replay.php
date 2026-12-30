<?php

declare(strict_types=1);

use RiceMath\Pressure\Measured;
use RiceMath\Pressure\Pressure;

require __DIR__ . '/Check.php';

Check::load();

function camel(string $snake): string
{
    $words = explode('_', $snake);
    return array_shift($words) . implode('', array_map('ucfirst', $words));
}

/** Relative 1e-9; a result near 0 may differ by 1e-12 of the largest input (cancellation). */
function close(float $got, float $want, float $scale): bool
{
    return abs($got - $want) <= 1e-9 * abs($want) + 1e-12 * $scale;
}

/** The enum case for an option text of the data: equal name, else a name that contains it. */
function member(string $type, string $option): ?\BackedEnum
{
    $contains = null;
    foreach ($type::cases() as $case) {
        $name = strtolower($case->name);
        $wanted = str_replace('_', '', $option);
        if ($name === $wanted) {
            return $case;
        }
        if (str_contains($name, $wanted)) {
            $contains = $case;
        }
    }
    return $contains;
}

/** @return list<mixed> */
function arguments(ReflectionMethod $m, array $values, array $options, bool $measured): array
{
    $args = [];
    $v = 0;
    $o = 0;
    foreach ($m->getParameters() as $p) {
        $type = $p->getType();
        $name = $type instanceof ReflectionNamedType ? $type->getName() : '';
        if (is_subclass_of($name, \BackedEnum::class)) {
            $args[] = member($name, $options[$o++] ?? '');
        } elseif ($p->getName() === 'correlation') {
            $args[] = null;
        } else {
            $x = (float) $values[$v++];
            $args[] = $measured ? new Measured($x, 0.0) : $x;
        }
    }
    return $args;
}

function field(mixed $result, string $name): float
{
    if (is_float($result)) {
        return $result;
    }
    if ($result instanceof \RiceMath\Pressure\Uncertain) {
        return $result->value;
    }
    $v = $result->{camel($name)};
    return $v instanceof \RiceMath\Pressure\Uncertain ? $v->value : (float) $v;
}

$rows = 0;
$replayed = [];
foreach (['cylinder', 'thickness', 'external', 'piping'] as $file) {
    $lines = Check::lines("tests/data/$file.tsv");
    foreach (array_slice($lines, 1) as $line) {
        $c = explode("\t", $line);
        if (count($c) < 6) {
            continue;
        }
        $name = camel($c[0]);
        if (!method_exists(Pressure::class, $name)) {
            Check::fail("no method for {$c[0]}");
            continue;
        }
        $replayed[$name] = true;
        $options = $c[2] === '-' ? [] : preg_split('/:/', $c[2]);
        $values = explode(';', $c[3]);
        $scale = max(array_map(static fn($v) => abs((float) $v), $values));
        $want = (float) $c[5];
        try {
            $m = new ReflectionMethod(Pressure::class, $name);
            $got = field($m->invokeArgs(null, arguments($m, $values, $options, false)), $c[4]);
            Check::that(close($got, $want, $scale), "{$c[0]} {$c[1]} {$c[4]}: got $got, expected $want");
            if (method_exists(Pressure::class, $name . 'Uncertain')) {
                $um = new ReflectionMethod(Pressure::class, $name . 'Uncertain');
                $gu = field($um->invokeArgs(null, arguments($um, $values, $options, true)), $c[4]);
                Check::that(close($gu, $want, $scale), "{$c[0]} {$c[1]} uncertain form: got $gu");
            }
            $rows++;
        } catch (\Throwable $e) {
            Check::fail("{$c[0]} {$c[1]}: " . $e->getMessage());
        }
    }
}
// The C library has no float (single precision) form, so there is nothing to replay in float.
echo "replay: the C library has no float form; only double is replayed\n";
$class = new ReflectionClass(Pressure::class);
foreach ($class->getMethods(ReflectionMethod::IS_STATIC) as $method) {
    $n = $method->getName();
    if (!str_ends_with($n, 'Uncertain') && !str_ends_with($n, 'Batch') && !isset($replayed[$n])) {
        echo "replay: no data for $n: no row in tests/data/*.tsv (not a failure)\n";
    }
}
Check::finish('replay', $rows, 100);
