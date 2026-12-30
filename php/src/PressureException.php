<?php

declare(strict_types=1);

namespace RiceMath\Pressure;

/**
 * The error of a call: the kind and the fields of the error detail of the C library.
 * `configLine` is the line of the C field `line`; `start` and `end` give the place in a config text.
 */
final class PressureException extends \RuntimeException
{
    public function __construct(
        public readonly ErrorKind $kind,
        public readonly string $argument = '',
        public readonly string $reason = '',
        public readonly int $configLine = 0,
        public readonly int $start = 0,
        public readonly int $end = 0,
        public readonly ?int $badIndex = null,
        public readonly int $status = 0,
    ) {
        $text = $kind->name . ($argument === '' ? '' : ' in ' . $argument)
            . ($reason === '' ? '' : ': ' . $reason);
        parent::__construct($text, $status);
    }

    /** Make the exception from a status code and the detail of the C library. */
    public static function fromDetail(int $status, \FFI\CData $detail): self
    {
        return new self(
            ErrorKind::tryFrom($status) ?? ErrorKind::Unknown,
            \FFI::string($detail->argument),
            \FFI::string($detail->reason),
            (int) $detail->line,
            (int) $detail->start,
            (int) $detail->end,
            null,
            $status,
        );
    }

    /** Make the exception for an error that the PHP code finds. */
    public static function fromKind(ErrorKind $kind, string $reason): self
    {
        return new self($kind, '', $reason, 0, 0, 0, null, $kind->value);
    }

    /** The same error with the index of the bad row of a batch call. */
    public function withBadIndex(int $index): self
    {
        return new self(
            $this->kind,
            $this->argument,
            $this->reason,
            $this->configLine,
            $this->start,
            $this->end,
            $index,
            $this->status,
        );
    }
}
