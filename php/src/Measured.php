<?php

declare(strict_types=1);

namespace RiceMath\Pressure;

/** A number with its standard deviation, the input of an uncertain call. */
final readonly class Measured
{
    public function __construct(public float $value, public float $stdDev = 0.0)
    {
    }

    /** A number with standard deviation 0. */
    public static function exact(float $value): self
    {
        return new self($value, 0.0);
    }
}
