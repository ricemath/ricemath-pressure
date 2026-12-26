# Calibrations

A calibration set holds the fitted coefficients of one relation from one paper, with its citation key and the range
where the paper fitted it. This version ships no calibration set: the list is empty.

Rule: a set is shipped only when its source was read and the reading agrees with the record of the project. A user can
make a set of their own with a struct expression or by changing a copy of a named set; it has the key that the user gives it.

The module `cylinder` uses no calibration set.

The modules `external` and `limit` use no calibration set. The coefficients 2.42 and 0.45 are part of the printed form of formula [9] and are named in its documentation.

The module `piping` uses no calibration set and no setting.

The Fortran module (`fortran/`) uses the same calibration sets through the C library.

The Java package `com.ricemath.pressure` shows the same sets through `Settings.describe()` (see `java/README.md`).

## C#

The C# assembly (`csharp/`) uses the same sets through the C library and has no calibration data of its own.

## MATLAB and GNU Octave

The MATLAB and GNU Octave package `matlab/` ships the same calibration sets, because it calls the same C library.

Excel: the calibration sets are not used by an Excel function in this version. See `excel/README.md`.

The COBOL package (`cobol/README.md`) ships no calibration set.

## Ada

The Ada library (`ada/README.md`) ships no calibration set.

## Perl

The Perl package lists no calibration set: none is shipped yet (`spec/calibrations/shipped.tsv`).

The Excel add-in `excel-xll/` has no calibration call yet; see `excel-xll/README.md`.
