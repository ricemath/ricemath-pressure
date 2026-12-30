<?php

declare(strict_types=1);

namespace RiceMath\Pressure;

/** The calls of the C library that the generated methods use. */
final class Native
{
    private static ?\FFI $ffi = null;

    private function __construct()
    {
    }

    /** The loaded library, loaded one time. */
    public static function ffi(): \FFI
    {
        self::$ffi ??= Library::load();
        return self::$ffi;
    }

    /**
     * Call one function of the C library and throw when the status is not 0.
     *
     * @param list<mixed> $args the arguments before the error detail
     */
    private static function invoke(string $name, array $args): void
    {
        $ffi = self::ffi();
        $detail = $ffi->new('rm_pressure_detail');
        $args[] = \FFI::addr($detail);
        $status = $ffi->{'rm_pressure_' . $name}(...$args);
        if ($status !== 0) {
            throw PressureException::fromDetail($status, $detail);
        }
    }

    /**
     * A function with one number as the result.
     *
     * @param list<float|int> $args
     */
    public static function scalar(string $name, array $args): float
    {
        $out = self::ffi()->new('double[1]');
        self::invoke($name, [...$args, $out]);
        return (float) $out[0];
    }

    /**
     * A function with a struct as the result.
     *
     * @param list<float|int> $args
     */
    public static function record(string $name, string $struct, array $args): \FFI\CData
    {
        $out = self::ffi()->new($struct);
        self::invoke($name, [...$args, \FFI::addr($out)]);
        return $out;
    }

    /**
     * Make the arrays for values, standard deviations and the correlation matrix.
     *
     * @param list<Measured> $meas
     * @param array<int, array<int, float>>|null $correlation
     * @return array{0: \FFI\CData, 1: \FFI\CData, 2: ?\FFI\CData}
     */
    private static function inputs(array $meas, ?array $correlation): array
    {
        $ffi = self::ffi();
        $n = count($meas);
        $values = $ffi->new("double[$n]");
        $sds = $ffi->new("double[$n]");
        foreach ($meas as $i => $m) {
            $values[$i] = $m->value;
            $sds[$i] = $m->stdDev;
        }
        if ($correlation === null) {
            return [$values, $sds, null];
        }
        $matrix = $ffi->new('double[' . ($n * $n) . ']');
        for ($i = 0; $i < $n; $i++) {
            for ($j = 0; $j < $n; $j++) {
                $matrix[$i * $n + $j] = (float) ($correlation[$i][$j] ?? ($i === $j ? 1.0 : 0.0));
            }
        }
        return [$values, $sds, $matrix];
    }

    private static function uncertain(float $value, float $sd, int $kind, \FFI\CData $input): Uncertain
    {
        return new Uncertain(
            $value,
            $sd,
            WarningKind::tryFrom($kind) ?? WarningKind::None,
            \FFI::string($input),
        );
    }

    /**
     * A propagate function with one result.
     *
     * @param list<Measured> $meas
     * @param array<int, array<int, float>>|null $correlation
     * @param list<int> $codes
     */
    public static function uncertainScalar(
        string $name,
        array $meas,
        ?array $correlation,
        array $codes,
    ): Uncertain {
        $ffi = self::ffi();
        [$values, $sds, $matrix] = self::inputs($meas, $correlation);
        $out = $ffi->new('rm_pressure_uncertain');
        $gradient = $ffi->new('double[' . count($meas) . ']');
        self::invoke($name, [$values, $sds, $matrix, ...$codes, \FFI::addr($out), $gradient]);
        return self::uncertain(
            (float) $out->value,
            (float) $out->std_dev,
            (int) $out->warning_kind,
            $out->warning_input,
        );
    }

    /**
     * A propagate function with several results.
     *
     * @param list<Measured> $meas
     * @param array<int, array<int, float>>|null $correlation
     * @param list<int> $codes
     * @return list<Uncertain>
     */
    public static function uncertainFields(
        string $name,
        array $meas,
        ?array $correlation,
        array $codes,
        int $count,
    ): array {
        $ffi = self::ffi();
        [$values, $sds, $matrix] = self::inputs($meas, $correlation);
        $out = $ffi->new("rm_pressure_field[$count]");
        $gradient = $ffi->new('double[' . (count($meas) * $count) . ']');
        self::invoke($name, [$values, $sds, $matrix, ...$codes, $out, $gradient]);
        $result = [];
        for ($i = 0; $i < $count; $i++) {
            $f = $out[$i];
            if ($f->status !== 0) {
                throw PressureException::fromKind(
                    ErrorKind::tryFrom((int) $f->status) ?? ErrorKind::Unknown,
                    "output $i failed",
                );
            }
            $result[] = self::uncertain(
                (float) $f->value,
                (float) $f->std_dev,
                (int) $f->warning_kind,
                $f->warning_input,
            );
        }
        return $result;
    }

    /**
     * A batch function: one result for each row of the columns.
     *
     * @param list<array<int, float>> $columns
     * @return list<float>
     */
    public static function batch(string $name, array $columns): array
    {
        $n = count($columns[0]);
        foreach ($columns as $column) {
            if (count($column) !== $n) {
                throw PressureException::fromKind(
                    ErrorKind::LengthMismatch,
                    'the columns have not the same length',
                );
            }
        }
        if ($n === 0) {
            return [];
        }
        $ffi = self::ffi();
        $args = [];
        foreach ($columns as $column) {
            $c = $ffi->new("double[$n]");
            foreach (array_values($column) as $i => $x) {
                $c[$i] = (float) $x;
            }
            $args[] = $c;
        }
        $out = $ffi->new("double[$n]");
        $bad = $ffi->new('size_t[1]');
        try {
            self::invoke($name, [...$args, $n, $out, $bad]);
        } catch (PressureException $e) {
            throw $e->withBadIndex((int) $bad[0]);
        }
        $result = [];
        for ($i = 0; $i < $n; $i++) {
            $result[] = (float) $out[$i];
        }
        return $result;
    }
}
