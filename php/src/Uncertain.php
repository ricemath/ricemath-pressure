<?php

declare(strict_types=1);

namespace RiceMath\Pressure;

/** A result with its standard deviation and its note (a warning, or none). */
final readonly class Uncertain
{
    public function __construct(
        public float $value,
        public float $stdDev,
        public WarningKind $warning = WarningKind::None,
        public string $warningInput = '',
    ) {
    }

    /** The note as text: an empty string when there is no warning. */
    public function note(): string
    {
        if ($this->warning === WarningKind::None) {
            return '';
        }
        return $this->warning->name . ' (' . $this->warningInput . ')';
    }
}
