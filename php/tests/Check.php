<?php

declare(strict_types=1);

/** Small helpers of the test programs: count failures, find the repository, set up the package. */
final class Check
{
    private static int $failures = 0;

    public static function root(): string
    {
        return dirname(__DIR__, 2);
    }

    public static function load(): void
    {
        error_reporting(E_ALL);
        set_error_handler(static function (int $no, string $text, string $file, int $line): bool {
            self::fail("PHP message: $text ($file:$line)");
            return true;
        });
        require_once self::root() . '/php/src/autoload.php';
    }

    public static function fail(string $message): void
    {
        self::$failures++;
        echo "FAIL: $message\n";
    }

    public static function that(bool $ok, string $message): void
    {
        if (!$ok) {
            self::fail($message);
        }
    }

    /** Print the result and exit with 1 when something failed or too little was checked. */
    public static function finish(string $name, int $checked, int $minimum): never
    {
        if ($checked < $minimum) {
            self::fail("only $checked checks, expected at least $minimum");
        }
        echo "$name: $checked checks, " . self::$failures . " failures\n";
        exit(self::$failures === 0 ? 0 : 1);
    }

    /** @return list<string> the lines of a file of the repository */
    public static function lines(string $file): array
    {
        $text = file_get_contents(self::root() . '/' . $file);
        return $text === false ? [] : explode("\n", $text);
    }
}
