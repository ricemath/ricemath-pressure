<?php

declare(strict_types=1);

namespace RiceMath\Pressure;

/** Find and load the C library. */
final class Library
{
    private const NAME = 'ricemath_pressure_capi';

    private function __construct()
    {
    }

    /** The file name of the library on this system. */
    public static function fileName(): string
    {
        return match (PHP_OS_FAMILY) {
            'Windows' => self::NAME . '.dll',
            'Darwin' => 'lib' . self::NAME . '.dylib',
            default => 'lib' . self::NAME . '.so',
        };
    }

    /**
     * The places to try, in order: the variable RICEMATH_PRESSURE_LIB, the folder php/lib/,
     * then the search of the system.
     *
     * @return list<string>
     */
    public static function candidates(): array
    {
        $found = [];
        $env = getenv('RICEMATH_PRESSURE_LIB');
        if (is_string($env) && $env !== '') {
            $found[] = $env;
        }
        $found[] = dirname(__DIR__) . DIRECTORY_SEPARATOR . 'lib' . DIRECTORY_SEPARATOR
            . self::fileName();
        $found[] = self::fileName();
        return $found;
    }

    /** Load the library with the C declarations. */
    public static function load(): \FFI
    {
        if (!extension_loaded('ffi')) {
            throw PressureException::fromKind(
                ErrorKind::Internal,
                'the PHP extension ffi is not loaded; set ffi.enable=1 (see the page of the package)',
            );
        }
        $declarations = (string) file_get_contents(__DIR__ . '/declarations.h');
        $tried = [];
        foreach (self::candidates() as $path) {
            try {
                return \FFI::cdef($declarations, $path);
            } catch (\FFI\Exception $e) {
                $tried[] = $path . ' (' . $e->getMessage() . ')';
            }
        }
        throw PressureException::fromKind(
            ErrorKind::Internal,
            'the C library was not found; tried: ' . implode('; ', $tried),
        );
    }
}
