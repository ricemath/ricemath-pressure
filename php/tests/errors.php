<?php

declare(strict_types=1);

use RiceMath\Pressure\ErrorKind;
use RiceMath\Pressure\Measured;
use RiceMath\Pressure\Pressure;
use RiceMath\Pressure\PressureException;

require __DIR__ . '/Check.php';

Check::load();
$n = 0;

function expectError(callable $call, ErrorKind $kind, string $what): ?PressureException
{
    global $n;
    $n++;
    try {
        $call();
    } catch (PressureException $e) {
        Check::that($e->kind === $kind, "$what: kind {$e->kind->name}, expected {$kind->name}");
        return $e;
    }
    Check::fail("$what: no exception");
    return null;
}

$e = expectError(
    static fn() => Pressure::lameHoopStress(5e7, 0.0, 0.05, 0.1, 0.2),
    ErrorKind::OutOfRange,
    'radius outside the wall',
);
Check::that($e !== null && $e->argument === 'r', 'the exception names the argument r');
Check::that($e !== null && $e->reason !== '', 'the exception has a reason');
expectError(
    static fn() => Pressure::lameHoopStress(NAN, 0.0, 0.05, 0.1, 0.05),
    ErrorKind::OutOfRange,
    'not a number is refused',
);
expectError(
    static fn() => Pressure::lameHoopStressUncertain(
        new Measured(5e7, -1.0),
        Measured::exact(0.0),
        Measured::exact(0.05),
        Measured::exact(0.1),
        Measured::exact(0.05),
    ),
    ErrorKind::BadStdDev,
    'negative standard deviation',
);
$e = expectError(
    static fn() => Pressure::cylinderThicknessHoopBatch(
        [2e6, -1.0, 2e6],
        [0.5, 0.5, 0.5],
        [1.38e8, 1.38e8, 1.38e8],
        [0.85, 0.85, 0.85],
    ),
    ErrorKind::OutOfRange,
    'batch with a bad row',
);
Check::that($e !== null && $e->badIndex === 1, 'the batch error gives the index of the bad row');
expectError(
    static fn() => Pressure::cylinderThicknessHoopBatch([2e6], [0.5, 0.5], [1.38e8], [0.85]),
    ErrorKind::LengthMismatch,
    'columns of different length',
);
Check::that(Pressure::cylinderThicknessHoopBatch([], [], [], []) === [], 'an empty batch gives an empty list');
$n++;
Check::finish('errors', $n, 5);
