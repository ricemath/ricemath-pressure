<?php
// DO NOT EDIT: written by tools/gen_php.py from capi/include/ricemath_pressure.h.
declare(strict_types=1);

namespace RiceMath\Pressure;

/** Every formula of the library. Units are SI; angles are in radians. */
final class Pressure
{
    private function __construct()
    {
    }

    /**
     * Thin-wall membrane stresses: p in Pa, r and t in m.
     *
     * @throws PressureException
     */
    public static function thinWallMembraneStresses(
        float $p,
        float $r,
        float $t,
        Shape $shape,
        Ends $ends,
    ): Membrane
    {
        $r = Native::record('thin_wall_membrane_stresses', 'rm_pressure_membrane', [$p, $r, $t, $shape->value, $ends->value]);
        return new Membrane($r->hoop, $r->axial, $r->radial);
    }

    /**
     * Thin-wall membrane stresses: p in Pa, r and t in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function thinWallMembraneStressesUncertain(
        Measured $p,
        Measured $r,
        Measured $t,
        Shape $shape,
        Ends $ends,
        ?array $correlation = null,
    ): MembraneUncertain
    {
        $u = Native::uncertainFields('thin_wall_membrane_stresses_propagate', [$p, $r, $t], $correlation, [$shape->value, $ends->value], 3);
        return new MembraneUncertain($u[0], $u[1], $u[2]);
    }

    /**
     * Thin-wall thickness in m: p in Pa, r in m, sigma_allow in Pa.
     *
     * @throws PressureException
     */
    public static function thinWallRequiredThickness(
        float $p,
        float $r,
        float $sigmaAllow,
        float $jointEfficiency,
        Shape $shape,
    ): float
    {
        return Native::scalar('thin_wall_required_thickness', [$p, $r, $sigmaAllow, $jointEfficiency, $shape->value]);
    }

    /**
     * Thin-wall thickness in m: p in Pa, r in m, sigma_allow in Pa., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function thinWallRequiredThicknessUncertain(
        Measured $p,
        Measured $r,
        Measured $sigmaAllow,
        Measured $jointEfficiency,
        Shape $shape,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('thin_wall_required_thickness_propagate', [$p, $r, $sigmaAllow, $jointEfficiency], $correlation, [$shape->value]);
    }

    /**
     * Lame radial stress in Pa at radius r in m.
     *
     * @throws PressureException
     */
    public static function lameRadialStress(
        float $pI,
        float $pO,
        float $rI,
        float $rO,
        float $r,
    ): float
    {
        return Native::scalar('lame_radial_stress', [$pI, $pO, $rI, $rO, $r]);
    }

    /**
     * Lame radial stress in Pa at radius r in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function lameRadialStressUncertain(
        Measured $pI,
        Measured $pO,
        Measured $rI,
        Measured $rO,
        Measured $r,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('lame_radial_stress_propagate', [$pI, $pO, $rI, $rO, $r], $correlation, []);
    }

    /**
     * Lame hoop stress in Pa at radius r in m.
     *
     * @throws PressureException
     */
    public static function lameHoopStress(
        float $pI,
        float $pO,
        float $rI,
        float $rO,
        float $r,
    ): float
    {
        return Native::scalar('lame_hoop_stress', [$pI, $pO, $rI, $rO, $r]);
    }

    /**
     * Lame hoop stress in Pa at radius r in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function lameHoopStressUncertain(
        Measured $pI,
        Measured $pO,
        Measured $rI,
        Measured $rO,
        Measured $r,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('lame_hoop_stress_propagate', [$pI, $pO, $rI, $rO, $r], $correlation, []);
    }

    /**
     * Axial stress of a thick cylinder in Pa.
     *
     * @throws PressureException
     */
    public static function thickCylinderAxialStress(
        float $pI,
        float $pO,
        float $rI,
        float $rO,
        float $nu,
        Ends $ends,
    ): float
    {
        return Native::scalar('thick_cylinder_axial_stress', [$pI, $pO, $rI, $rO, $nu, $ends->value]);
    }

    /**
     * Axial stress of a thick cylinder in Pa., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function thickCylinderAxialStressUncertain(
        Measured $pI,
        Measured $pO,
        Measured $rI,
        Measured $rO,
        Measured $nu,
        Ends $ends,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('thick_cylinder_axial_stress_propagate', [$pI, $pO, $rI, $rO, $nu], $correlation, [$ends->value]);
    }

    /**
     * Radial movement in m at radius r; e_modulus in Pa.
     *
     * @throws PressureException
     */
    public static function lameRadialDisplacement(
        float $pI,
        float $pO,
        float $rI,
        float $rO,
        float $r,
        float $eModulus,
        float $nu,
        Ends $ends,
    ): float
    {
        return Native::scalar('lame_radial_displacement', [$pI, $pO, $rI, $rO, $r, $eModulus, $nu, $ends->value]);
    }

    /**
     * Radial movement in m at radius r; e_modulus in Pa., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function lameRadialDisplacementUncertain(
        Measured $pI,
        Measured $pO,
        Measured $rI,
        Measured $rO,
        Measured $r,
        Measured $eModulus,
        Measured $nu,
        Ends $ends,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('lame_radial_displacement_propagate', [$pI, $pO, $rI, $rO, $r, $eModulus, $nu], $correlation, [$ends->value]);
    }

    /**
     * Stresses at the bore of a thick cylinder; sy in Pa.
     *
     * @throws PressureException
     */
    public static function thickCylinderBoreCheck(
        float $pI,
        float $pO,
        float $rI,
        float $rO,
        float $nu,
        float $sy,
        Ends $ends,
    ): BoreCheck
    {
        $r = Native::record('thick_cylinder_bore_check', 'rm_pressure_bore_check', [$pI, $pO, $rI, $rO, $nu, $sy, $ends->value]);
        return new BoreCheck($r->radial, $r->hoop, $r->axial, $r->von_mises, $r->tresca, $r->safety_factor);
    }

    /**
     * Stresses at the bore of a thick cylinder; sy in Pa., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function thickCylinderBoreCheckUncertain(
        Measured $pI,
        Measured $pO,
        Measured $rI,
        Measured $rO,
        Measured $nu,
        Measured $sy,
        Ends $ends,
        ?array $correlation = null,
    ): BoreCheckUncertain
    {
        $u = Native::uncertainFields('thick_cylinder_bore_check_propagate', [$pI, $pO, $rI, $rO, $nu, $sy], $correlation, [$ends->value], 6);
        return new BoreCheckUncertain($u[0], $u[1], $u[2], $u[3], $u[4], $u[5]);
    }

    /**
     * Stresses of a thick sphere at radius r in m.
     *
     * @throws PressureException
     */
    public static function thickSphereStresses(
        float $pI,
        float $pO,
        float $rI,
        float $rO,
        float $r,
    ): ThickSphere
    {
        $r = Native::record('thick_sphere_stresses', 'rm_pressure_thick_sphere', [$pI, $pO, $rI, $rO, $r]);
        return new ThickSphere($r->radial, $r->hoop);
    }

    /**
     * Stresses of a thick sphere at radius r in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function thickSphereStressesUncertain(
        Measured $pI,
        Measured $pO,
        Measured $rI,
        Measured $rO,
        Measured $r,
        ?array $correlation = null,
    ): ThickSphereUncertain
    {
        $u = Native::uncertainFields('thick_sphere_stresses_propagate', [$pI, $pO, $rI, $rO, $r], $correlation, [], 2);
        return new ThickSphereUncertain($u[0], $u[1]);
    }

    /**
     * Contact pressure in Pa of a shrink fit; delta is the radial interference in m.
     *
     * @throws PressureException
     */
    public static function compoundCylinderInterfacePressure(
        float $delta,
        float $rI,
        float $rC,
        float $rO,
        float $eInner,
        float $nuInner,
        float $eOuter,
        float $nuOuter,
    ): float
    {
        return Native::scalar('compound_cylinder_interface_pressure', [$delta, $rI, $rC, $rO, $eInner, $nuInner, $eOuter, $nuOuter]);
    }

    /**
     * Contact pressure in Pa of a shrink fit; delta is the radial interference in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function compoundCylinderInterfacePressureUncertain(
        Measured $delta,
        Measured $rI,
        Measured $rC,
        Measured $rO,
        Measured $eInner,
        Measured $nuInner,
        Measured $eOuter,
        Measured $nuOuter,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('compound_cylinder_interface_pressure_propagate', [$delta, $rI, $rC, $rO, $eInner, $nuInner, $eOuter, $nuOuter], $correlation, []);
    }

    /**
     * Stresses of a compound cylinder at radius r in m.
     *
     * @throws PressureException
     */
    public static function compoundCylinderStresses(
        float $delta,
        float $pI,
        float $pO,
        float $rI,
        float $rC,
        float $rO,
        float $eInner,
        float $nuInner,
        float $eOuter,
        float $nuOuter,
        float $r,
    ): CompoundStresses
    {
        $r = Native::record('compound_cylinder_stresses', 'rm_pressure_compound_stresses', [$delta, $pI, $pO, $rI, $rC, $rO, $eInner, $nuInner, $eOuter, $nuOuter, $r]);
        return new CompoundStresses($r->radial, $r->hoop);
    }

    /**
     * Stresses of a compound cylinder at radius r in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function compoundCylinderStressesUncertain(
        Measured $delta,
        Measured $pI,
        Measured $pO,
        Measured $rI,
        Measured $rC,
        Measured $rO,
        Measured $eInner,
        Measured $nuInner,
        Measured $eOuter,
        Measured $nuOuter,
        Measured $r,
        ?array $correlation = null,
    ): CompoundStressesUncertain
    {
        $u = Native::uncertainFields('compound_cylinder_stresses_propagate', [$delta, $pI, $pO, $rI, $rC, $rO, $eInner, $nuInner, $eOuter, $nuOuter, $r], $correlation, [], 2);
        return new CompoundStressesUncertain($u[0], $u[1]);
    }

    /**
     * Wall thickness in m of a cylinder for the hoop stress limit s in Pa and joint efficiency e.
     *
     * @throws PressureException
     */
    public static function cylinderThicknessHoop(float $p, float $r, float $s, float $e): float
    {
        return Native::scalar('cylinder_thickness_hoop', [$p, $r, $s, $e]);
    }

    /**
     * Wall thickness in m of a cylinder for the hoop stress limit s in Pa and joint efficiency e., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function cylinderThicknessHoopUncertain(
        Measured $p,
        Measured $r,
        Measured $s,
        Measured $e,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('cylinder_thickness_hoop_propagate', [$p, $r, $s, $e], $correlation, []);
    }

    /**
     * Batch cylinder_thickness_hoop: inputs in Pa, m, Pa, joint factor; results in m.
     *
     * @return list<float>
     * @throws PressureException
     */
    public static function cylinderThicknessHoopBatch(array $p, array $r, array $s, array $e): array
    {
        return Native::batch('cylinder_thickness_hoop_batch', [$p, $r, $s, $e]);
    }

    /**
     * Pressure in Pa of a cylinder wall t in m for the hoop stress limit.
     *
     * @throws PressureException
     */
    public static function cylinderPressureHoop(float $t, float $r, float $s, float $e): float
    {
        return Native::scalar('cylinder_pressure_hoop', [$t, $r, $s, $e]);
    }

    /**
     * Pressure in Pa of a cylinder wall t in m for the hoop stress limit., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function cylinderPressureHoopUncertain(
        Measured $t,
        Measured $r,
        Measured $s,
        Measured $e,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('cylinder_pressure_hoop_propagate', [$t, $r, $s, $e], $correlation, []);
    }

    /**
     * Batch cylinder_pressure_hoop: inputs in m, m, Pa, joint factor; results in Pa.
     *
     * @return list<float>
     * @throws PressureException
     */
    public static function cylinderPressureHoopBatch(array $t, array $r, array $s, array $e): array
    {
        return Native::batch('cylinder_pressure_hoop_batch', [$t, $r, $s, $e]);
    }

    /**
     * Wall thickness in m of a closed-end cylinder for the axial stress limit.
     *
     * @throws PressureException
     */
    public static function cylinderThicknessAxial(float $p, float $r, float $s, float $e): float
    {
        return Native::scalar('cylinder_thickness_axial', [$p, $r, $s, $e]);
    }

    /**
     * Wall thickness in m of a closed-end cylinder for the axial stress limit., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function cylinderThicknessAxialUncertain(
        Measured $p,
        Measured $r,
        Measured $s,
        Measured $e,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('cylinder_thickness_axial_propagate', [$p, $r, $s, $e], $correlation, []);
    }

    /**
     * Pressure in Pa of a closed-end cylinder wall t in m for the axial stress limit.
     *
     * @throws PressureException
     */
    public static function cylinderPressureAxial(float $t, float $r, float $s, float $e): float
    {
        return Native::scalar('cylinder_pressure_axial', [$t, $r, $s, $e]);
    }

    /**
     * Pressure in Pa of a closed-end cylinder wall t in m for the axial stress limit., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function cylinderPressureAxialUncertain(
        Measured $t,
        Measured $r,
        Measured $s,
        Measured $e,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('cylinder_pressure_axial_propagate', [$t, $r, $s, $e], $correlation, []);
    }

    /**
     * Wall thickness in m of a sphere.
     *
     * @throws PressureException
     */
    public static function sphereThickness(float $p, float $r, float $s, float $e): float
    {
        return Native::scalar('sphere_thickness', [$p, $r, $s, $e]);
    }

    /**
     * Wall thickness in m of a sphere., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function sphereThicknessUncertain(
        Measured $p,
        Measured $r,
        Measured $s,
        Measured $e,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('sphere_thickness_propagate', [$p, $r, $s, $e], $correlation, []);
    }

    /**
     * Pressure in Pa of a sphere wall t in m.
     *
     * @throws PressureException
     */
    public static function spherePressure(float $t, float $r, float $s, float $e): float
    {
        return Native::scalar('sphere_pressure', [$t, $r, $s, $e]);
    }

    /**
     * Pressure in Pa of a sphere wall t in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function spherePressureUncertain(
        Measured $t,
        Measured $r,
        Measured $s,
        Measured $e,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('sphere_pressure_propagate', [$t, $r, $s, $e], $correlation, []);
    }

    /**
     * Membrane stresses of an ellipsoidal head; a and b in m.
     *
     * @throws PressureException
     */
    public static function ellipsoidalHeadStresses(
        float $p,
        float $a,
        float $b,
        float $t,
    ): HeadStresses
    {
        $r = Native::record('ellipsoidal_head_stresses', 'rm_pressure_head_stresses', [$p, $a, $b, $t]);
        return new HeadStresses($r->crown, $r->equator_meridian, $r->equator_hoop);
    }

    /**
     * Membrane stresses of an ellipsoidal head; a and b in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function ellipsoidalHeadStressesUncertain(
        Measured $p,
        Measured $a,
        Measured $b,
        Measured $t,
        ?array $correlation = null,
    ): HeadStressesUncertain
    {
        $u = Native::uncertainFields('ellipsoidal_head_stresses_propagate', [$p, $a, $b, $t], $correlation, [], 3);
        return new HeadStressesUncertain($u[0], $u[1], $u[2]);
    }

    /**
     * Thickness in m of an ellipsoidal head.
     *
     * @throws PressureException
     */
    public static function ellipsoidalHeadThickness(
        float $p,
        float $a,
        float $b,
        float $s,
        float $e,
    ): float
    {
        return Native::scalar('ellipsoidal_head_thickness', [$p, $a, $b, $s, $e]);
    }

    /**
     * Thickness in m of an ellipsoidal head., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function ellipsoidalHeadThicknessUncertain(
        Measured $p,
        Measured $a,
        Measured $b,
        Measured $s,
        Measured $e,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('ellipsoidal_head_thickness_propagate', [$p, $a, $b, $s, $e], $correlation, []);
    }

    /**
     * Pressure in Pa of an ellipsoidal head of wall t in m.
     *
     * @throws PressureException
     */
    public static function ellipsoidalHeadPressure(
        float $t,
        float $a,
        float $b,
        float $s,
        float $e,
    ): float
    {
        return Native::scalar('ellipsoidal_head_pressure', [$t, $a, $b, $s, $e]);
    }

    /**
     * Pressure in Pa of an ellipsoidal head of wall t in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function ellipsoidalHeadPressureUncertain(
        Measured $t,
        Measured $a,
        Measured $b,
        Measured $s,
        Measured $e,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('ellipsoidal_head_pressure_propagate', [$t, $a, $b, $s, $e], $correlation, []);
    }

    /**
     * Stresses of a cone; alpha in rad.
     *
     * @throws PressureException
     */
    public static function conicalShellStresses(
        float $p,
        float $r,
        float $t,
        float $alpha,
    ): ConeStresses
    {
        $r = Native::record('conical_shell_stresses', 'rm_pressure_cone_stresses', [$p, $r, $t, $alpha]);
        return new ConeStresses($r->hoop, $r->meridian);
    }

    /**
     * Stresses of a cone; alpha in rad., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function conicalShellStressesUncertain(
        Measured $p,
        Measured $r,
        Measured $t,
        Measured $alpha,
        ?array $correlation = null,
    ): ConeStressesUncertain
    {
        $u = Native::uncertainFields('conical_shell_stresses_propagate', [$p, $r, $t, $alpha], $correlation, [], 2);
        return new ConeStressesUncertain($u[0], $u[1]);
    }

    /**
     * Thickness in m of a cone; alpha in rad.
     *
     * @throws PressureException
     */
    public static function conicalShellThickness(
        float $p,
        float $r,
        float $s,
        float $e,
        float $alpha,
    ): float
    {
        return Native::scalar('conical_shell_thickness', [$p, $r, $s, $e, $alpha]);
    }

    /**
     * Thickness in m of a cone; alpha in rad., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function conicalShellThicknessUncertain(
        Measured $p,
        Measured $r,
        Measured $s,
        Measured $e,
        Measured $alpha,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('conical_shell_thickness_propagate', [$p, $r, $s, $e, $alpha], $correlation, []);
    }

    /**
     * Pressure in Pa of a cone of wall t in m; alpha in rad.
     *
     * @throws PressureException
     */
    public static function conicalShellPressure(
        float $t,
        float $r,
        float $s,
        float $e,
        float $alpha,
    ): float
    {
        return Native::scalar('conical_shell_pressure', [$t, $r, $s, $e, $alpha]);
    }

    /**
     * Pressure in Pa of a cone of wall t in m; alpha in rad., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function conicalShellPressureUncertain(
        Measured $t,
        Measured $r,
        Measured $s,
        Measured $e,
        Measured $alpha,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('conical_shell_pressure_propagate', [$t, $r, $s, $e, $alpha], $correlation, []);
    }

    /**
     * Thickness in m of a flat circular cover.
     *
     * @throws PressureException
     */
    public static function flatCircularCoverThickness(
        float $p,
        float $a,
        float $s,
        float $e,
        float $nu,
        CoverEdge $edge,
    ): float
    {
        return Native::scalar('flat_circular_cover_thickness', [$p, $a, $s, $e, $nu, $edge->value]);
    }

    /**
     * Thickness in m of a flat circular cover., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function flatCircularCoverThicknessUncertain(
        Measured $p,
        Measured $a,
        Measured $s,
        Measured $e,
        Measured $nu,
        CoverEdge $edge,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('flat_circular_cover_thickness_propagate', [$p, $a, $s, $e, $nu], $correlation, [$edge->value]);
    }

    /**
     * Pressure in Pa of a flat circular cover of wall t in m.
     *
     * @throws PressureException
     */
    public static function flatCircularCoverPressure(
        float $t,
        float $a,
        float $s,
        float $e,
        float $nu,
        CoverEdge $edge,
    ): float
    {
        return Native::scalar('flat_circular_cover_pressure', [$t, $a, $s, $e, $nu, $edge->value]);
    }

    /**
     * Pressure in Pa of a flat circular cover of wall t in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function flatCircularCoverPressureUncertain(
        Measured $t,
        Measured $a,
        Measured $s,
        Measured $e,
        Measured $nu,
        CoverEdge $edge,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('flat_circular_cover_pressure_propagate', [$t, $a, $s, $e, $nu], $correlation, [$edge->value]);
    }

    /**
     * Area balance of an opening in m^2.
     *
     * @throws PressureException
     */
    public static function openingAreaBalance(
        float $d,
        float $tR,
        float $t,
        float $width,
        float $tN,
        float $tRn,
        float $height,
        float $extra,
    ): OpeningBalance
    {
        $r = Native::record('opening_area_balance', 'rm_pressure_opening_balance', [$d, $tR, $t, $width, $tN, $tRn, $height, $extra]);
        return new OpeningBalance($r->removed, $r->shell, $r->nozzle, $r->extra, $r->spare, $r->difference);
    }

    /**
     * Area balance of an opening in m^2., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function openingAreaBalanceUncertain(
        Measured $d,
        Measured $tR,
        Measured $t,
        Measured $width,
        Measured $tN,
        Measured $tRn,
        Measured $height,
        Measured $extra,
        ?array $correlation = null,
    ): OpeningBalanceUncertain
    {
        $u = Native::uncertainFields('opening_area_balance_propagate', [$d, $tR, $t, $width, $tN, $tRn, $height, $extra], $correlation, [], 6);
        return new OpeningBalanceUncertain($u[0], $u[1], $u[2], $u[3], $u[4], $u[5]);
    }

    /**
     * Flange bolt loads in N and the bolt area in m^2.
     *
     * @throws PressureException
     */
    public static function flangeBoltLoads(
        float $g,
        float $b,
        float $p,
        float $gasketStressOperation,
        float $gasketStressSeating,
        float $boltStress,
    ): BoltLoads
    {
        $r = Native::record('flange_bolt_loads', 'rm_pressure_bolt_loads', [$g, $b, $p, $gasketStressOperation, $gasketStressSeating, $boltStress]);
        return new BoltLoads($r->operating, $r->seating, $r->governing, $r->bolt_area);
    }

    /**
     * Flange bolt loads in N and the bolt area in m^2., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function flangeBoltLoadsUncertain(
        Measured $g,
        Measured $b,
        Measured $p,
        Measured $gasketStressOperation,
        Measured $gasketStressSeating,
        Measured $boltStress,
        ?array $correlation = null,
    ): BoltLoadsUncertain
    {
        $u = Native::uncertainFields('flange_bolt_loads_propagate', [$g, $b, $p, $gasketStressOperation, $gasketStressSeating, $boltStress], $correlation, [], 4);
        return new BoltLoadsUncertain($u[0], $u[1], $u[2], $u[3]);
    }

    /**
     * Long-tube elastic collapse pressure in Pa: e in Pa, t and d in m.
     *
     * @throws PressureException
     */
    public static function externalCollapseLong(float $e, float $nu, float $t, float $d): float
    {
        return Native::scalar('external_collapse_long', [$e, $nu, $t, $d]);
    }

    /**
     * Long-tube elastic collapse pressure in Pa: e in Pa, t and d in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function externalCollapseLongUncertain(
        Measured $e,
        Measured $nu,
        Measured $t,
        Measured $d,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('external_collapse_long_propagate', [$e, $nu, $t, $d], $correlation, []);
    }

    /**
     * Finite-length collapse pressure in Pa: e in Pa, t, d and length in m.
     *
     * @throws PressureException
     */
    public static function externalCollapseFinite(
        float $e,
        float $nu,
        float $t,
        float $d,
        float $length,
    ): float
    {
        return Native::scalar('external_collapse_finite', [$e, $nu, $t, $d, $length]);
    }

    /**
     * Finite-length collapse pressure in Pa: e in Pa, t, d and length in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function externalCollapseFiniteUncertain(
        Measured $e,
        Measured $nu,
        Measured $t,
        Measured $d,
        Measured $length,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('external_collapse_finite_propagate', [$e, $nu, $t, $d, $length], $correlation, []);
    }

    /**
     * The larger of the two collapse pressures in Pa, and the formula that governs.
     *
     * @throws PressureException
     */
    public static function externalCollapse(
        float $e,
        float $nu,
        float $t,
        float $d,
        float $length,
    ): CollapseResult
    {
        $r = Native::record('external_collapse', 'rm_pressure_collapse_result', [$e, $nu, $t, $d, $length]);
        return new CollapseResult($r->pressure, (int) $r->governing);
    }

    /**
     * Hoop strain at elastic collapse (no unit): d, t and length in m.
     *
     * @throws PressureException
     */
    public static function externalStrainFactor(float $nu, float $d, float $t, float $length): float
    {
        return Native::scalar('external_strain_factor', [$nu, $d, $t, $length]);
    }

    /**
     * Hoop strain at elastic collapse (no unit): d, t and length in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function externalStrainFactorUncertain(
        Measured $nu,
        Measured $d,
        Measured $t,
        Measured $length,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('external_strain_factor_propagate', [$nu, $d, $t, $length], $correlation, []);
    }

    /**
     * Longest unsupported length in m for the external pressure p in Pa and a design factor.
     *
     * @throws PressureException
     */
    public static function largestUnsupportedLength(
        float $p,
        float $e,
        float $nu,
        float $t,
        float $d,
        float $designFactor,
    ): LengthLimit
    {
        $r = Native::record('largest_unsupported_length', 'rm_pressure_length_limit', [$p, $e, $nu, $t, $d, $designFactor]);
        return new LengthLimit((int) $r->kind, $r->length);
    }

    /**
     * Autofrettage pressure in Pa: radii and c in m, sy in Pa.
     *
     * @throws PressureException
     */
    public static function autofrettagePressure(
        float $rI,
        float $rO,
        float $c,
        float $sy,
        Criterion $criterion,
    ): float
    {
        return Native::scalar('autofrettage_pressure', [$rI, $rO, $c, $sy, $criterion->value]);
    }

    /**
     * Autofrettage pressure in Pa: radii and c in m, sy in Pa., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function autofrettagePressureUncertain(
        Measured $rI,
        Measured $rO,
        Measured $c,
        Measured $sy,
        Criterion $criterion,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('autofrettage_pressure_propagate', [$rI, $rO, $c, $sy], $correlation, [$criterion->value]);
    }

    /**
     * Residual stresses in Pa at radius r in m after autofrettage.
     *
     * @throws PressureException
     */
    public static function autofrettageResidualStresses(
        float $rI,
        float $rO,
        float $c,
        float $sy,
        Criterion $criterion,
        float $r,
    ): AutofrettageResidual
    {
        $r = Native::record('autofrettage_residual_stresses', 'rm_pressure_autofrettage_residual', [$rI, $rO, $c, $sy, $criterion->value, $r]);
        return new AutofrettageResidual($r->radial, $r->hoop, (int) $r->bore_reyields);
    }

    /**
     * Residual stresses in Pa at radius r in m after autofrettage., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function autofrettageResidualStressesUncertain(
        Measured $rI,
        Measured $rO,
        Measured $c,
        Measured $sy,
        Criterion $criterion,
        Measured $r,
        ?array $correlation = null,
    ): AutofrettageResidualUncertain
    {
        $u = Native::uncertainFields('autofrettage_residual_stresses_propagate', [$rI, $rO, $c, $sy, $r], $correlation, [$criterion->value], 2);
        return new AutofrettageResidualUncertain($u[0], $u[1]);
    }

    /**
     * Pressure of full yield in Pa (not a burst pressure): radii in m, sy in Pa.
     *
     * @throws PressureException
     */
    public static function fullYieldPressure(
        float $rI,
        float $rO,
        float $sy,
        Criterion $criterion,
    ): float
    {
        return Native::scalar('full_yield_pressure', [$rI, $rO, $sy, $criterion->value]);
    }

    /**
     * Pressure of full yield in Pa (not a burst pressure): radii in m, sy in Pa., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function fullYieldPressureUncertain(
        Measured $rI,
        Measured $rO,
        Measured $sy,
        Criterion $criterion,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('full_yield_pressure_propagate', [$rI, $rO, $sy], $correlation, [$criterion->value]);
    }

    /**
     * Thermal stresses in Pa of a thick cylinder: dt in K, radii in m.
     *
     * @throws PressureException
     */
    public static function thickCylinderThermalStress(
        float $e,
        float $alpha,
        float $nu,
        float $rI,
        float $rO,
        float $dt,
        float $r,
    ): ThermalStresses
    {
        $r = Native::record('thick_cylinder_thermal_stress', 'rm_pressure_thermal_stresses', [$e, $alpha, $nu, $rI, $rO, $dt, $r]);
        return new ThermalStresses($r->radial, $r->hoop, $r->axial);
    }

    /**
     * Thermal stresses in Pa of a thick cylinder: dt in K, radii in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function thickCylinderThermalStressUncertain(
        Measured $e,
        Measured $alpha,
        Measured $nu,
        Measured $rI,
        Measured $rO,
        Measured $dt,
        Measured $r,
        ?array $correlation = null,
    ): ThermalStressesUncertain
    {
        $u = Native::uncertainFields('thick_cylinder_thermal_stress_propagate', [$e, $alpha, $nu, $rI, $rO, $dt, $r], $correlation, [], 3);
        return new ThermalStressesUncertain($u[0], $u[1], $u[2]);
    }

    /**
     * Pipe wall in m for p and s in Pa and d_o in m.
     *
     * @throws PressureException
     */
    public static function pipePressureThickness(float $p, float $dO, float $s): float
    {
        return Native::scalar('pipe_pressure_thickness', [$p, $dO, $s]);
    }

    /**
     * Pipe wall in m for p and s in Pa and d_o in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function pipePressureThicknessUncertain(
        Measured $p,
        Measured $dO,
        Measured $s,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('pipe_pressure_thickness_propagate', [$p, $dO, $s], $correlation, []);
    }

    /**
     * Batch pipe_pressure_thickness: inputs in Pa, m, Pa; results in m.
     *
     * @return list<float>
     * @throws PressureException
     */
    public static function pipePressureThicknessBatch(array $p, array $dO, array $s): array
    {
        return Native::batch('pipe_pressure_thickness_batch', [$p, $dO, $s]);
    }

    /**
     * Pipe wall in m, p d_o / (2 s).
     *
     * @throws PressureException
     */
    public static function pipePressureThicknessSimple(float $p, float $dO, float $s): float
    {
        return Native::scalar('pipe_pressure_thickness_simple', [$p, $dO, $s]);
    }

    /**
     * Pipe wall in m, p d_o / (2 s)., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function pipePressureThicknessSimpleUncertain(
        Measured $p,
        Measured $dO,
        Measured $s,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('pipe_pressure_thickness_simple_propagate', [$p, $dO, $s], $correlation, []);
    }

    /**
     * Batch pipe_pressure_thickness_simple: inputs in Pa, m, Pa; results in m.
     *
     * @return list<float>
     * @throws PressureException
     */
    public static function pipePressureThicknessSimpleBatch(array $p, array $dO, array $s): array
    {
        return Native::batch('pipe_pressure_thickness_simple_batch', [$p, $dO, $s]);
    }

    /**
     * Pressure in Pa of a pipe wall t in m.
     *
     * @throws PressureException
     */
    public static function pipePressureFromThickness(float $t, float $dO, float $s): float
    {
        return Native::scalar('pipe_pressure_from_thickness', [$t, $dO, $s]);
    }

    /**
     * Pressure in Pa of a pipe wall t in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function pipePressureFromThicknessUncertain(
        Measured $t,
        Measured $dO,
        Measured $s,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('pipe_pressure_from_thickness_propagate', [$t, $dO, $s], $correlation, []);
    }

    /**
     * Wall plus allowances in m.
     *
     * @throws PressureException
     */
    public static function pipeThicknessWithAllowances(float $t, float $c): float
    {
        return Native::scalar('pipe_thickness_with_allowances', [$t, $c]);
    }

    /**
     * Wall plus allowances in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function pipeThicknessWithAllowancesUncertain(
        Measured $t,
        Measured $c,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('pipe_thickness_with_allowances_propagate', [$t, $c], $correlation, []);
    }

    /**
     * Thickness in m to order for a mill tolerance tol (a fraction).
     *
     * @throws PressureException
     */
    public static function pipeOrderThickness(float $tM, float $tol): float
    {
        return Native::scalar('pipe_order_thickness', [$tM, $tol]);
    }

    /**
     * Thickness in m to order for a mill tolerance tol (a fraction)., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function pipeOrderThicknessUncertain(
        Measured $tM,
        Measured $tol,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('pipe_order_thickness_propagate', [$tM, $tol], $correlation, []);
    }

    /**
     * Bending stress in Pa from moments in N m and section modulus z in m^3.
     *
     * @throws PressureException
     */
    public static function pipeBendingStress(
        float $mIn,
        float $mOut,
        float $iIn,
        float $iOut,
        float $z,
    ): float
    {
        return Native::scalar('pipe_bending_stress', [$mIn, $mOut, $iIn, $iOut, $z]);
    }

    /**
     * Bending stress in Pa from moments in N m and section modulus z in m^3., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function pipeBendingStressUncertain(
        Measured $mIn,
        Measured $mOut,
        Measured $iIn,
        Measured $iOut,
        Measured $z,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('pipe_bending_stress_propagate', [$mIn, $mOut, $iIn, $iOut, $z], $correlation, []);
    }

    /**
     * Batch pipe_bending_stress: inputs in N m, N m, factors, factors, m^3; results in Pa.
     *
     * @return list<float>
     * @throws PressureException
     */
    public static function pipeBendingStressBatch(
        array $mIn,
        array $mOut,
        array $iIn,
        array $iOut,
        array $z,
    ): array
    {
        return Native::batch('pipe_bending_stress_batch', [$mIn, $mOut, $iIn, $iOut, $z]);
    }

    /**
     * Torsion stress in Pa: m_t in N m, z in m^3.
     *
     * @throws PressureException
     */
    public static function pipeTorsionStress(float $mT, float $z): float
    {
        return Native::scalar('pipe_torsion_stress', [$mT, $z]);
    }

    /**
     * Torsion stress in Pa: m_t in N m, z in m^3., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function pipeTorsionStressUncertain(
        Measured $mT,
        Measured $z,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('pipe_torsion_stress_propagate', [$mT, $z], $correlation, []);
    }

    /**
     * Displacement stress range in Pa.
     *
     * @throws PressureException
     */
    public static function pipeDisplacementStress(float $sA, float $sB, float $sT): float
    {
        return Native::scalar('pipe_displacement_stress', [$sA, $sB, $sT]);
    }

    /**
     * Displacement stress range in Pa., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function pipeDisplacementStressUncertain(
        Measured $sA,
        Measured $sB,
        Measured $sT,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('pipe_displacement_stress_propagate', [$sA, $sB, $sT], $correlation, []);
    }

    /**
     * Batch pipe_displacement_stress: inputs in Pa; results in Pa.
     *
     * @return list<float>
     * @throws PressureException
     */
    public static function pipeDisplacementStressBatch(array $sA, array $sB, array $sT): array
    {
        return Native::batch('pipe_displacement_stress_batch', [$sA, $sB, $sT]);
    }

    /**
     * Sustained stress in Pa: p in Pa, d and t in m, f_axial in N, moments in N m, area in m^2, z in m^3.
     *
     * @throws PressureException
     */
    public static function pipeSustainedStress(
        float $p,
        float $d,
        float $t,
        float $fAxial,
        float $mIn,
        float $mOut,
        float $mT,
        float $iIn,
        float $iOut,
        float $area,
        float $z,
    ): float
    {
        return Native::scalar('pipe_sustained_stress', [$p, $d, $t, $fAxial, $mIn, $mOut, $mT, $iIn, $iOut, $area, $z]);
    }

    /**
     * Sustained stress in Pa: p in Pa, d and t in m, f_axial in N, moments in N m, area in m^2, z in m^3., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function pipeSustainedStressUncertain(
        Measured $p,
        Measured $d,
        Measured $t,
        Measured $fAxial,
        Measured $mIn,
        Measured $mOut,
        Measured $mT,
        Measured $iIn,
        Measured $iOut,
        Measured $area,
        Measured $z,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('pipe_sustained_stress_propagate', [$p, $d, $t, $fAxial, $mIn, $mOut, $mT, $iIn, $iOut, $area, $z], $correlation, []);
    }

    /**
     * Ratio and margin of the sustained stress s_l against the permitted stress s_h (Pa).
     *
     * @throws PressureException
     */
    public static function pipeSustainedCheck(float $sL, float $sH): SustainedCheck
    {
        $r = Native::record('pipe_sustained_check', 'rm_pressure_sustained_check', [$sL, $sH]);
        return new SustainedCheck($r->ratio, $r->margin);
    }

    /**
     * Ratio and margin of the sustained stress s_l against the permitted stress s_h (Pa)., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function pipeSustainedCheckUncertain(
        Measured $sL,
        Measured $sH,
        ?array $correlation = null,
    ): SustainedCheckUncertain
    {
        $u = Native::uncertainFields('pipe_sustained_check_propagate', [$sL, $sH], $correlation, [], 2);
        return new SustainedCheckUncertain($u[0], $u[1]);
    }

    /**
     * Bending moments in N m of a vessel on two saddles: q in N, lengths in m.
     *
     * @throws PressureException
     */
    public static function saddleBendingMoments(
        float $q,
        float $l,
        float $r,
        float $h,
        float $a,
    ): SaddleMoments
    {
        $r = Native::record('saddle_bending_moments', 'rm_pressure_saddle_moments', [$q, $l, $r, $h, $a]);
        return new SaddleMoments($r->midspan, $r->saddle);
    }

    /**
     * Bending moments in N m of a vessel on two saddles: q in N, lengths in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function saddleBendingMomentsUncertain(
        Measured $q,
        Measured $l,
        Measured $r,
        Measured $h,
        Measured $a,
        ?array $correlation = null,
    ): SaddleMomentsUncertain
    {
        $u = Native::uncertainFields('saddle_bending_moments_propagate', [$q, $l, $r, $h, $a], $correlation, [], 2);
        return new SaddleMomentsUncertain($u[0], $u[1]);
    }

    /**
     * Longitudinal stress in Pa at a saddle: m in N m, r and t in m, k1 no unit.
     *
     * @throws PressureException
     */
    public static function saddleLongitudinalStress(float $m, float $r, float $t, float $k1): float
    {
        return Native::scalar('saddle_longitudinal_stress', [$m, $r, $t, $k1]);
    }

    /**
     * Longitudinal stress in Pa at a saddle: m in N m, r and t in m, k1 no unit., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function saddleLongitudinalStressUncertain(
        Measured $m,
        Measured $r,
        Measured $t,
        Measured $k1,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('saddle_longitudinal_stress_propagate', [$m, $r, $t, $k1], $correlation, []);
    }

    /**
     * Batch saddle_longitudinal_stress: inputs in N m, m, m, factor; results in Pa.
     *
     * @return list<float>
     * @throws PressureException
     */
    public static function saddleLongitudinalStressBatch(
        array $m,
        array $r,
        array $t,
        array $k1,
    ): array
    {
        return Native::batch('saddle_longitudinal_stress_batch', [$m, $r, $t, $k1]);
    }

    /**
     * Shear stress in Pa at a saddle: v in N, r and t in m.
     *
     * @throws PressureException
     */
    public static function saddleShearStress(float $v, float $r, float $t): float
    {
        return Native::scalar('saddle_shear_stress', [$v, $r, $t]);
    }

    /**
     * Shear stress in Pa at a saddle: v in N, r and t in m., with a standard deviation for each number.
     *
     * @param array<int, array<int, float>>|null $correlation square matrix, or null
     * @throws PressureException
     */
    public static function saddleShearStressUncertain(
        Measured $v,
        Measured $r,
        Measured $t,
        ?array $correlation = null,
    ): Uncertain
    {
        return Native::uncertainScalar('saddle_shear_stress_propagate', [$v, $r, $t], $correlation, []);
    }

    /**
     * Batch saddle_shear_stress: inputs in N, m, m; results in Pa.
     *
     * @return list<float>
     * @throws PressureException
     */
    public static function saddleShearStressBatch(array $v, array $r, array $t): array
    {
        return Native::batch('saddle_shear_stress_batch', [$v, $r, $t]);
    }

}
