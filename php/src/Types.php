<?php
// DO NOT EDIT: written by tools/gen_php.py from capi/include/ricemath_pressure.h.
declare(strict_types=1);

namespace RiceMath\Pressure;

enum WarningKind: int
{
    case None = 0;
    case NearLimit = 1;
    case OutsideCalibration = 2;
}

enum Shape: int
{
    case Cylinder = 0;
    case Sphere = 1;
}

enum Ends: int
{
    case Open = 0;
    case Closed = 1;
    case PlaneStrain = 2;
}

enum CoverEdge: int
{
    case Clamped = 0;
    case FreeTurning = 1;
}

enum Criterion: int
{
    case Tresca = 0;
    case VonMisesClosedEnds = 1;
}

enum ErrorKind: int
{
    case OutOfRange = 1;
    case NotFinite = 2;
    case BadSetting = 3;
    case BadStdDev = 10;
    case BadCorrelation = 11;
    case Unavailable = 12;
    case LengthMismatch = 13;
    case ConfigUnknownKey = 20;
    case ConfigUnknownSet = 21;
    case ConfigBadNumber = 22;
    case ConfigOutOfRange = 23;
    case ConfigNegativeStdDev = 24;
    case ConfigBadSyntax = 25;
    case ConfigTooDeep = 26;
    case ConfigDuplicateKey = 27;
    case ConfigDuplicateSection = 28;
    case ConfigNotSupported = 29;
    case NullPointer = 100;
    case Internal = 101;
    case BufferTooSmall = 102;
    case Unknown = -1;
}

final readonly class Membrane
{
    public function __construct(
        public float $hoop,
        public float $axial,
        public float $radial,
    ) {
    }
}

final readonly class MembraneUncertain
{
    public function __construct(
        public Uncertain $hoop,
        public Uncertain $axial,
        public Uncertain $radial,
    ) {
    }
}

final readonly class ThickSphere
{
    public function __construct(
        public float $radial,
        public float $hoop,
    ) {
    }
}

final readonly class ThickSphereUncertain
{
    public function __construct(
        public Uncertain $radial,
        public Uncertain $hoop,
    ) {
    }
}

final readonly class BoreCheck
{
    public function __construct(
        public float $radial,
        public float $hoop,
        public float $axial,
        public float $vonMises,
        public float $tresca,
        public float $safetyFactor,
    ) {
    }
}

final readonly class BoreCheckUncertain
{
    public function __construct(
        public Uncertain $radial,
        public Uncertain $hoop,
        public Uncertain $axial,
        public Uncertain $vonMises,
        public Uncertain $tresca,
        public Uncertain $safetyFactor,
    ) {
    }
}

final readonly class CompoundStresses
{
    public function __construct(
        public float $radial,
        public float $hoop,
    ) {
    }
}

final readonly class CompoundStressesUncertain
{
    public function __construct(
        public Uncertain $radial,
        public Uncertain $hoop,
    ) {
    }
}

final readonly class HeadStresses
{
    public function __construct(
        public float $crown,
        public float $equatorMeridian,
        public float $equatorHoop,
    ) {
    }
}

final readonly class HeadStressesUncertain
{
    public function __construct(
        public Uncertain $crown,
        public Uncertain $equatorMeridian,
        public Uncertain $equatorHoop,
    ) {
    }
}

final readonly class ConeStresses
{
    public function __construct(
        public float $hoop,
        public float $meridian,
    ) {
    }
}

final readonly class ConeStressesUncertain
{
    public function __construct(
        public Uncertain $hoop,
        public Uncertain $meridian,
    ) {
    }
}

final readonly class OpeningBalance
{
    public function __construct(
        public float $removed,
        public float $shell,
        public float $nozzle,
        public float $extra,
        public float $spare,
        public float $difference,
    ) {
    }
}

final readonly class OpeningBalanceUncertain
{
    public function __construct(
        public Uncertain $removed,
        public Uncertain $shell,
        public Uncertain $nozzle,
        public Uncertain $extra,
        public Uncertain $spare,
        public Uncertain $difference,
    ) {
    }
}

final readonly class BoltLoads
{
    public function __construct(
        public float $operating,
        public float $seating,
        public float $governing,
        public float $boltArea,
    ) {
    }
}

final readonly class BoltLoadsUncertain
{
    public function __construct(
        public Uncertain $operating,
        public Uncertain $seating,
        public Uncertain $governing,
        public Uncertain $boltArea,
    ) {
    }
}

final readonly class CollapseResult
{
    public function __construct(
        public float $pressure,
        public int $governing,
    ) {
    }
}

final readonly class LengthLimit
{
    public function __construct(
        public int $kind,
        public float $length,
    ) {
    }
}

final readonly class AutofrettageResidual
{
    public function __construct(
        public float $radial,
        public float $hoop,
        public int $boreReyields,
    ) {
    }
}

final readonly class AutofrettageResidualUncertain
{
    public function __construct(
        public Uncertain $radial,
        public Uncertain $hoop,
    ) {
    }
}

final readonly class ThermalStresses
{
    public function __construct(
        public float $radial,
        public float $hoop,
        public float $axial,
    ) {
    }
}

final readonly class ThermalStressesUncertain
{
    public function __construct(
        public Uncertain $radial,
        public Uncertain $hoop,
        public Uncertain $axial,
    ) {
    }
}

final readonly class SustainedCheck
{
    public function __construct(
        public float $ratio,
        public float $margin,
    ) {
    }
}

final readonly class SustainedCheckUncertain
{
    public function __construct(
        public Uncertain $ratio,
        public Uncertain $margin,
    ) {
    }
}

final readonly class SaddleMoments
{
    public function __construct(
        public float $midspan,
        public float $saddle,
    ) {
    }
}

final readonly class SaddleMomentsUncertain
{
    public function __construct(
        public Uncertain $midspan,
        public Uncertain $saddle,
    ) {
    }
}
