# Written by tools/gen_perl.py from capi/include/ricemath_pressure.h. Generated: do not edit.
package Math::RiceMath::Pressure::Functions;
use strict;
use warnings;

our $VERSION = '0.1.0';

our %ENUMS = (
    WarningKind     => { NONE      => 0, NEAR_LIMIT            => 1, OUTSIDE_CALIBRATION => 2 },
    Shape           => { CYLINDER  => 0, SPHERE                => 1 },
    Ends            => { OPEN      => 0, CLOSED                => 1, PLANE_STRAIN => 2 },
    CoverEdge       => { CLAMPED   => 0, FREE_TURNING          => 1 },
    CollapseFormula => { LONG_TUBE => 0, FINITE_LENGTH         => 1 },
    Criterion       => { TRESCA    => 0, VON_MISES_CLOSED_ENDS => 1 },
    LengthLimitKind => { ANY       => 0, LIMITED               => 1 },
);

our %STRUCTS = (
    membrane     => { size => 24, fields => [ [ 'hoop',   'd', 0 ], [ 'axial', 'd', 8 ], [ 'radial', 'd', 16 ] ] },
    thick_sphere => { size => 16, fields => [ [ 'radial', 'd', 0 ], [ 'hoop',  'd', 8 ] ] },
    bore_check   => {
        size   => 48,
        fields => [
            [ 'radial',        'd', 0 ],
            [ 'hoop',          'd', 8 ],
            [ 'axial',         'd', 16 ],
            [ 'von_mises',     'd', 24 ],
            [ 'tresca',        'd', 32 ],
            [ 'safety_factor', 'd', 40 ]
        ]
    },
    compound_stresses => { size => 16, fields => [ [ 'radial', 'd', 0 ], [ 'hoop', 'd', 8 ] ] },
    head_stresses     => { size => 24, fields => [ [ 'crown', 'd', 0 ], [ 'equator_meridian', 'd', 8 ], [ 'equator_hoop', 'd', 16 ] ] },
    cone_stresses     => { size => 16, fields => [ [ 'hoop', 'd', 0 ], [ 'meridian', 'd', 8 ] ] },
    opening_balance   => {
        size   => 48,
        fields => [
            [ 'removed',    'd', 0 ],
            [ 'shell',      'd', 8 ],
            [ 'nozzle',     'd', 16 ],
            [ 'extra',      'd', 24 ],
            [ 'spare',      'd', 32 ],
            [ 'difference', 'd', 40 ]
        ]
    },
    bolt_loads =>
        { size => 32, fields => [ [ 'operating', 'd', 0 ], [ 'seating', 'd', 8 ], [ 'governing', 'd', 16 ], [ 'bolt_area', 'd', 24 ] ] },
    collapse_result       => { size => 16, fields => [ [ 'pressure', 'd', 0 ], [ 'governing', 'i', 8 ] ] },
    length_limit          => { size => 16, fields => [ [ 'kind', 'i', 0 ], [ 'length', 'd', 8 ] ] },
    autofrettage_residual => { size => 24, fields => [ [ 'radial', 'd', 0 ], [ 'hoop', 'd', 8 ], [ 'bore_reyields', 'i', 16 ] ] },
    thermal_stresses      => { size => 24, fields => [ [ 'radial', 'd', 0 ], [ 'hoop', 'd', 8 ], [ 'axial', 'd', 16 ] ] },
    sustained_check       => { size => 16, fields => [ [ 'ratio', 'd', 0 ], [ 'margin', 'd', 8 ] ] },
    saddle_moments        => { size => 16, fields => [ [ 'midspan', 'd', 0 ], [ 'saddle', 'd', 8 ] ] },
);

our %FUNCTIONS = (
    thin_wall_membrane_stresses => {
        doc       => 'Thin-wall membrane stresses: `p` in Pa, `r` and `t` in m.',
        args      => [ [ 'p', 'd' ], [ 'r', 'd' ], [ 't', 'd' ], [ 'shape', 'e', 'Shape' ], [ 'ends', 'e', 'Ends' ] ],
        out       => 'membrane',
        uncertain => [ 'hoop', 'axial', 'radial' ]
    },
    thin_wall_required_thickness => {
        doc       => 'Thin-wall thickness in m: `p` in Pa, `r` in m, `sigma_allow` in Pa.',
        args      => [ [ 'p', 'd' ], [ 'r', 'd' ], [ 'sigma_allow', 'd' ], [ 'joint_efficiency', 'd' ], [ 'shape', 'e', 'Shape' ] ],
        out       => 'double',
        uncertain => []
    },
    lame_radial_stress => {
        doc       => 'Lame radial stress in Pa at radius `r` in m.',
        args      => [ [ 'p_i', 'd' ], [ 'p_o', 'd' ], [ 'r_i', 'd' ], [ 'r_o', 'd' ], [ 'r', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    lame_hoop_stress => {
        doc       => 'Lame hoop stress in Pa at radius `r` in m.',
        args      => [ [ 'p_i', 'd' ], [ 'p_o', 'd' ], [ 'r_i', 'd' ], [ 'r_o', 'd' ], [ 'r', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    thick_cylinder_axial_stress => {
        doc       => 'Axial stress of a thick cylinder in Pa.',
        args      => [ [ 'p_i', 'd' ], [ 'p_o', 'd' ], [ 'r_i', 'd' ], [ 'r_o', 'd' ], [ 'nu', 'd' ], [ 'ends', 'e', 'Ends' ] ],
        out       => 'double',
        uncertain => []
    },
    lame_radial_displacement => {
        doc  => 'Radial movement in m at radius `r`; `e_modulus` in Pa.',
        args => [
            [ 'p_i',       'd' ],
            [ 'p_o',       'd' ],
            [ 'r_i',       'd' ],
            [ 'r_o',       'd' ],
            [ 'r',         'd' ],
            [ 'e_modulus', 'd' ],
            [ 'nu',        'd' ],
            [ 'ends',      'e', 'Ends' ]
        ],
        out       => 'double',
        uncertain => []
    },
    thick_cylinder_bore_check => {
        doc  => 'Stresses at the bore of a thick cylinder; `sy` in Pa.',
        args => [ [ 'p_i', 'd' ], [ 'p_o', 'd' ], [ 'r_i', 'd' ], [ 'r_o', 'd' ], [ 'nu', 'd' ], [ 'sy', 'd' ], [ 'ends', 'e', 'Ends' ] ],
        out  => 'bore_check',
        uncertain => [ 'radial', 'hoop', 'axial', 'von_mises', 'tresca', 'safety_factor' ]
    },
    thick_sphere_stresses => {
        doc       => 'Stresses of a thick sphere at radius `r` in m.',
        args      => [ [ 'p_i', 'd' ], [ 'p_o', 'd' ], [ 'r_i', 'd' ], [ 'r_o', 'd' ], [ 'r', 'd' ] ],
        out       => 'thick_sphere',
        uncertain => [ 'radial', 'hoop' ]
    },
    compound_cylinder_interface_pressure => {
        doc  => 'Contact pressure in Pa of a shrink fit; `delta` is the radial interference in m.',
        args => [
            [ 'delta',    'd' ],
            [ 'r_i',      'd' ],
            [ 'r_c',      'd' ],
            [ 'r_o',      'd' ],
            [ 'e_inner',  'd' ],
            [ 'nu_inner', 'd' ],
            [ 'e_outer',  'd' ],
            [ 'nu_outer', 'd' ]
        ],
        out       => 'double',
        uncertain => []
    },
    compound_cylinder_stresses => {
        doc  => 'Stresses of a compound cylinder at radius `r` in m.',
        args => [
            [ 'delta',    'd' ],
            [ 'p_i',      'd' ],
            [ 'p_o',      'd' ],
            [ 'r_i',      'd' ],
            [ 'r_c',      'd' ],
            [ 'r_o',      'd' ],
            [ 'e_inner',  'd' ],
            [ 'nu_inner', 'd' ],
            [ 'e_outer',  'd' ],
            [ 'nu_outer', 'd' ],
            [ 'r',        'd' ]
        ],
        out       => 'compound_stresses',
        uncertain => [ 'radial', 'hoop' ]
    },
    cylinder_thickness_hoop => {
        doc       => 'Wall thickness in m of a cylinder for the hoop stress limit `s` in Pa and joint efficiency `e`.',
        args      => [ [ 'p', 'd' ], [ 'r', 'd' ], [ 's', 'd' ], [ 'e', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    cylinder_pressure_hoop => {
        doc       => 'Pressure in Pa of a cylinder wall `t` in m for the hoop stress limit.',
        args      => [ [ 't', 'd' ], [ 'r', 'd' ], [ 's', 'd' ], [ 'e', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    cylinder_thickness_axial => {
        doc       => 'Wall thickness in m of a closed-end cylinder for the axial stress limit.',
        args      => [ [ 'p', 'd' ], [ 'r', 'd' ], [ 's', 'd' ], [ 'e', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    cylinder_pressure_axial => {
        doc       => 'Pressure in Pa of a closed-end cylinder wall `t` in m for the axial stress limit.',
        args      => [ [ 't', 'd' ], [ 'r', 'd' ], [ 's', 'd' ], [ 'e', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    sphere_thickness => {
        doc       => 'Wall thickness in m of a sphere.',
        args      => [ [ 'p', 'd' ], [ 'r', 'd' ], [ 's', 'd' ], [ 'e', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    sphere_pressure => {
        doc       => 'Pressure in Pa of a sphere wall `t` in m.',
        args      => [ [ 't', 'd' ], [ 'r', 'd' ], [ 's', 'd' ], [ 'e', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    ellipsoidal_head_stresses => {
        doc       => 'Membrane stresses of an ellipsoidal head; `a` and `b` in m.',
        args      => [ [ 'p', 'd' ], [ 'a', 'd' ], [ 'b', 'd' ], [ 't', 'd' ] ],
        out       => 'head_stresses',
        uncertain => [ 'crown', 'equator_meridian', 'equator_hoop' ]
    },
    ellipsoidal_head_thickness => {
        doc       => 'Thickness in m of an ellipsoidal head.',
        args      => [ [ 'p', 'd' ], [ 'a', 'd' ], [ 'b', 'd' ], [ 's', 'd' ], [ 'e', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    ellipsoidal_head_pressure => {
        doc       => 'Pressure in Pa of an ellipsoidal head of wall `t` in m.',
        args      => [ [ 't', 'd' ], [ 'a', 'd' ], [ 'b', 'd' ], [ 's', 'd' ], [ 'e', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    conical_shell_stresses => {
        doc       => 'Stresses of a cone; `alpha` in rad.',
        args      => [ [ 'p', 'd' ], [ 'r', 'd' ], [ 't', 'd' ], [ 'alpha', 'd' ] ],
        out       => 'cone_stresses',
        uncertain => [ 'hoop', 'meridian' ]
    },
    conical_shell_thickness => {
        doc       => 'Thickness in m of a cone; `alpha` in rad.',
        args      => [ [ 'p', 'd' ], [ 'r', 'd' ], [ 's', 'd' ], [ 'e', 'd' ], [ 'alpha', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    conical_shell_pressure => {
        doc       => 'Pressure in Pa of a cone of wall `t` in m; `alpha` in rad.',
        args      => [ [ 't', 'd' ], [ 'r', 'd' ], [ 's', 'd' ], [ 'e', 'd' ], [ 'alpha', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    flat_circular_cover_thickness => {
        doc       => 'Thickness in m of a flat circular cover.',
        args      => [ [ 'p', 'd' ], [ 'a', 'd' ], [ 's', 'd' ], [ 'e', 'd' ], [ 'nu', 'd' ], [ 'edge', 'e', 'CoverEdge' ] ],
        out       => 'double',
        uncertain => []
    },
    flat_circular_cover_pressure => {
        doc       => 'Pressure in Pa of a flat circular cover of wall `t` in m.',
        args      => [ [ 't', 'd' ], [ 'a', 'd' ], [ 's', 'd' ], [ 'e', 'd' ], [ 'nu', 'd' ], [ 'edge', 'e', 'CoverEdge' ] ],
        out       => 'double',
        uncertain => []
    },
    opening_area_balance => {
        doc  => 'Area balance of an opening in m^2.',
        args => [
            [ 'd',      'd' ],
            [ 't_r',    'd' ],
            [ 't',      'd' ],
            [ 'width',  'd' ],
            [ 't_n',    'd' ],
            [ 't_rn',   'd' ],
            [ 'height', 'd' ],
            [ 'extra',  'd' ]
        ],
        out       => 'opening_balance',
        uncertain => [ 'removed', 'shell', 'nozzle', 'extra', 'spare', 'difference' ]
    },
    flange_bolt_loads => {
        doc  => 'Flange bolt loads in N and the bolt area in m^2.',
        args => [
            [ 'g',                       'd' ],
            [ 'b',                       'd' ],
            [ 'p',                       'd' ],
            [ 'gasket_stress_operation', 'd' ],
            [ 'gasket_stress_seating',   'd' ],
            [ 'bolt_stress',             'd' ]
        ],
        out       => 'bolt_loads',
        uncertain => [ 'operating', 'seating', 'governing', 'bolt_area' ]
    },
    external_collapse_long => {
        doc       => 'Long-tube elastic collapse pressure in Pa: `e` in Pa, `t` and `d` in m.',
        args      => [ [ 'e', 'd' ], [ 'nu', 'd' ], [ 't', 'd' ], [ 'd', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    external_collapse_finite => {
        doc       => 'Finite-length collapse pressure in Pa: `e` in Pa, `t`, `d` and `length` in m.',
        args      => [ [ 'e', 'd' ], [ 'nu', 'd' ], [ 't', 'd' ], [ 'd', 'd' ], [ 'length', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    external_collapse => {
        doc       => 'The larger of the two collapse pressures in Pa, and the formula that governs.',
        args      => [ [ 'e', 'd' ], [ 'nu', 'd' ], [ 't', 'd' ], [ 'd', 'd' ], [ 'length', 'd' ] ],
        out       => 'collapse_result',
        uncertain => undef
    },
    external_strain_factor => {
        doc       => 'Hoop strain at elastic collapse (no unit): `d`, `t` and `length` in m.',
        args      => [ [ 'nu', 'd' ], [ 'd', 'd' ], [ 't', 'd' ], [ 'length', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    largest_unsupported_length => {
        doc       => 'Longest unsupported length in m for the external pressure `p` in Pa and a design factor.',
        args      => [ [ 'p', 'd' ], [ 'e', 'd' ], [ 'nu', 'd' ], [ 't', 'd' ], [ 'd', 'd' ], [ 'design_factor', 'd' ] ],
        out       => 'length_limit',
        uncertain => undef
    },
    autofrettage_pressure => {
        doc       => 'Autofrettage pressure in Pa: radii and `c` in m, `sy` in Pa.',
        args      => [ [ 'r_i', 'd' ], [ 'r_o', 'd' ], [ 'c', 'd' ], [ 'sy', 'd' ], [ 'criterion', 'e', 'Criterion' ] ],
        out       => 'double',
        uncertain => []
    },
    autofrettage_residual_stresses => {
        doc       => 'Residual stresses in Pa at radius `r` in m after autofrettage.',
        args      => [ [ 'r_i', 'd' ], [ 'r_o', 'd' ], [ 'c', 'd' ], [ 'sy', 'd' ], [ 'criterion', 'e', 'Criterion' ], [ 'r', 'd' ] ],
        out       => 'autofrettage_residual',
        uncertain => [ 'radial', 'hoop' ]
    },
    full_yield_pressure => {
        doc       => 'Pressure of full yield in Pa (not a burst pressure): radii in m, `sy` in Pa.',
        args      => [ [ 'r_i', 'd' ], [ 'r_o', 'd' ], [ 'sy', 'd' ], [ 'criterion', 'e', 'Criterion' ] ],
        out       => 'double',
        uncertain => []
    },
    thick_cylinder_thermal_stress => {
        doc       => 'Thermal stresses in Pa of a thick cylinder: `dt` in K, radii in m.',
        args      => [ [ 'e', 'd' ], [ 'alpha', 'd' ], [ 'nu', 'd' ], [ 'r_i', 'd' ], [ 'r_o', 'd' ], [ 'dt', 'd' ], [ 'r', 'd' ] ],
        out       => 'thermal_stresses',
        uncertain => [ 'radial', 'hoop', 'axial' ]
    },
    pipe_pressure_thickness => {
        doc       => 'Pipe wall in m for `p` and `s` in Pa and `d_o` in m.',
        args      => [ [ 'p', 'd' ], [ 'd_o', 'd' ], [ 's', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    pipe_pressure_thickness_simple => {
        doc       => 'Pipe wall in m, `p d_o / (2 s)`.',
        args      => [ [ 'p', 'd' ], [ 'd_o', 'd' ], [ 's', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    pipe_pressure_from_thickness => {
        doc       => 'Pressure in Pa of a pipe wall `t` in m.',
        args      => [ [ 't', 'd' ], [ 'd_o', 'd' ], [ 's', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    pipe_thickness_with_allowances =>
        { doc => 'Wall plus allowances in m.', args => [ [ 't', 'd' ], [ 'c', 'd' ] ], out => 'double', uncertain => [] },
    pipe_order_thickness => {
        doc       => 'Thickness in m to order for a mill tolerance `tol` (a fraction).',
        args      => [ [ 't_m', 'd' ], [ 'tol', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    pipe_bending_stress => {
        doc       => 'Bending stress in Pa from moments in N m and section modulus `z` in m^3.',
        args      => [ [ 'm_in', 'd' ], [ 'm_out', 'd' ], [ 'i_in', 'd' ], [ 'i_out', 'd' ], [ 'z', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    pipe_torsion_stress => {
        doc       => 'Torsion stress in Pa: `m_t` in N m, `z` in m^3.',
        args      => [ [ 'm_t', 'd' ], [ 'z', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    pipe_displacement_stress => {
        doc       => 'Displacement stress range in Pa.',
        args      => [ [ 's_a', 'd' ], [ 's_b', 'd' ], [ 's_t', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    pipe_sustained_stress => {
        doc  => 'Sustained stress in Pa: `p` in Pa, `d` and `t` in m, `f_axial` in N, moments in N m, `area` in m^2, `z` in m^3.',
        args => [
            [ 'p',       'd' ],
            [ 'd',       'd' ],
            [ 't',       'd' ],
            [ 'f_axial', 'd' ],
            [ 'm_in',    'd' ],
            [ 'm_out',   'd' ],
            [ 'm_t',     'd' ],
            [ 'i_in',    'd' ],
            [ 'i_out',   'd' ],
            [ 'area',    'd' ],
            [ 'z',       'd' ]
        ],
        out       => 'double',
        uncertain => []
    },
    pipe_sustained_check => {
        doc       => 'Ratio and margin of the sustained stress `s_l` against the permitted stress `s_h` (Pa).',
        args      => [ [ 's_l', 'd' ], [ 's_h', 'd' ] ],
        out       => 'sustained_check',
        uncertain => [ 'ratio', 'margin' ]
    },
    saddle_bending_moments => {
        doc       => 'Bending moments in N m of a vessel on two saddles: `q` in N, lengths in m.',
        args      => [ [ 'q', 'd' ], [ 'l', 'd' ], [ 'r', 'd' ], [ 'h', 'd' ], [ 'a', 'd' ] ],
        out       => 'saddle_moments',
        uncertain => [ 'midspan', 'saddle' ]
    },
    saddle_longitudinal_stress => {
        doc       => 'Longitudinal stress in Pa at a saddle: `m` in N m, `r` and `t` in m, `k1` no unit.',
        args      => [ [ 'm', 'd' ], [ 'r', 'd' ], [ 't', 'd' ], [ 'k1', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
    saddle_shear_stress => {
        doc       => 'Shear stress in Pa at a saddle: `v` in N, `r` and `t` in m.',
        args      => [ [ 'v', 'd' ], [ 'r', 'd' ], [ 't', 'd' ] ],
        out       => 'double',
        uncertain => []
    },
);

# key, unit, citation of each setting of the default set (spec/constants.tsv)
our @SETTINGS = (
    [
        'constants.gravitational_constant',
        'm^3 kg^-1 s^-2',
        'CODATA 2022 (Mohr, Newell, Taylor, Tiesinga 2024), arXiv:2409.03787, Table XXXII'
    ],
    [ 'constants.speed_of_light',     'm s^-1', 'CODATA 2022 (Mohr, Newell, Taylor, Tiesinga 2024), arXiv:2409.03787, Table XXXII' ],
    [ 'constants.planck_constant',    'J s',    'CODATA 2022 (Mohr, Newell, Taylor, Tiesinga 2024), arXiv:2409.03787, Table XXXII' ],
    [ 'constants.boltzmann_constant', 'J K^-1', 'CODATA 2022 (Mohr, Newell, Taylor, Tiesinga 2024), arXiv:2409.03787, Table XXXII' ],
    [ 'constants.elementary_charge',  'C',      'CODATA 2022 (Mohr, Newell, Taylor, Tiesinga 2024), arXiv:2409.03787, Table XXXII' ],
    [
        'constants.stefan_boltzmann_constant',
        'W m^-2 K^-4', 'CODATA 2022 (Mohr, Newell, Taylor, Tiesinga 2024), arXiv:2409.03787, Table XXXII'
    ],
);

sub thin_wall_membrane_stresses          { return Math::RiceMath::Pressure::call_function( 'thin_wall_membrane_stresses',          @_ ); }
sub thin_wall_required_thickness         { return Math::RiceMath::Pressure::call_function( 'thin_wall_required_thickness',         @_ ); }
sub lame_radial_stress                   { return Math::RiceMath::Pressure::call_function( 'lame_radial_stress',                   @_ ); }
sub lame_hoop_stress                     { return Math::RiceMath::Pressure::call_function( 'lame_hoop_stress',                     @_ ); }
sub thick_cylinder_axial_stress          { return Math::RiceMath::Pressure::call_function( 'thick_cylinder_axial_stress',          @_ ); }
sub lame_radial_displacement             { return Math::RiceMath::Pressure::call_function( 'lame_radial_displacement',             @_ ); }
sub thick_cylinder_bore_check            { return Math::RiceMath::Pressure::call_function( 'thick_cylinder_bore_check',            @_ ); }
sub thick_sphere_stresses                { return Math::RiceMath::Pressure::call_function( 'thick_sphere_stresses',                @_ ); }
sub compound_cylinder_interface_pressure { return Math::RiceMath::Pressure::call_function( 'compound_cylinder_interface_pressure', @_ ); }
sub compound_cylinder_stresses           { return Math::RiceMath::Pressure::call_function( 'compound_cylinder_stresses',           @_ ); }
sub cylinder_thickness_hoop              { return Math::RiceMath::Pressure::call_function( 'cylinder_thickness_hoop',              @_ ); }
sub cylinder_pressure_hoop               { return Math::RiceMath::Pressure::call_function( 'cylinder_pressure_hoop',               @_ ); }
sub cylinder_thickness_axial             { return Math::RiceMath::Pressure::call_function( 'cylinder_thickness_axial',             @_ ); }
sub cylinder_pressure_axial              { return Math::RiceMath::Pressure::call_function( 'cylinder_pressure_axial',              @_ ); }
sub sphere_thickness                     { return Math::RiceMath::Pressure::call_function( 'sphere_thickness',                     @_ ); }
sub sphere_pressure                      { return Math::RiceMath::Pressure::call_function( 'sphere_pressure',                      @_ ); }
sub ellipsoidal_head_stresses            { return Math::RiceMath::Pressure::call_function( 'ellipsoidal_head_stresses',            @_ ); }
sub ellipsoidal_head_thickness           { return Math::RiceMath::Pressure::call_function( 'ellipsoidal_head_thickness',           @_ ); }
sub ellipsoidal_head_pressure            { return Math::RiceMath::Pressure::call_function( 'ellipsoidal_head_pressure',            @_ ); }
sub conical_shell_stresses               { return Math::RiceMath::Pressure::call_function( 'conical_shell_stresses',               @_ ); }
sub conical_shell_thickness              { return Math::RiceMath::Pressure::call_function( 'conical_shell_thickness',              @_ ); }
sub conical_shell_pressure               { return Math::RiceMath::Pressure::call_function( 'conical_shell_pressure',               @_ ); }
sub flat_circular_cover_thickness        { return Math::RiceMath::Pressure::call_function( 'flat_circular_cover_thickness',        @_ ); }
sub flat_circular_cover_pressure         { return Math::RiceMath::Pressure::call_function( 'flat_circular_cover_pressure',         @_ ); }
sub opening_area_balance                 { return Math::RiceMath::Pressure::call_function( 'opening_area_balance',                 @_ ); }
sub flange_bolt_loads                    { return Math::RiceMath::Pressure::call_function( 'flange_bolt_loads',                    @_ ); }
sub external_collapse_long               { return Math::RiceMath::Pressure::call_function( 'external_collapse_long',               @_ ); }
sub external_collapse_finite             { return Math::RiceMath::Pressure::call_function( 'external_collapse_finite',             @_ ); }
sub external_collapse                    { return Math::RiceMath::Pressure::call_function( 'external_collapse',                    @_ ); }
sub external_strain_factor               { return Math::RiceMath::Pressure::call_function( 'external_strain_factor',               @_ ); }
sub largest_unsupported_length           { return Math::RiceMath::Pressure::call_function( 'largest_unsupported_length',           @_ ); }
sub autofrettage_pressure                { return Math::RiceMath::Pressure::call_function( 'autofrettage_pressure',                @_ ); }
sub autofrettage_residual_stresses       { return Math::RiceMath::Pressure::call_function( 'autofrettage_residual_stresses',       @_ ); }
sub full_yield_pressure                  { return Math::RiceMath::Pressure::call_function( 'full_yield_pressure',                  @_ ); }
sub thick_cylinder_thermal_stress        { return Math::RiceMath::Pressure::call_function( 'thick_cylinder_thermal_stress',        @_ ); }
sub pipe_pressure_thickness              { return Math::RiceMath::Pressure::call_function( 'pipe_pressure_thickness',              @_ ); }
sub pipe_pressure_thickness_simple       { return Math::RiceMath::Pressure::call_function( 'pipe_pressure_thickness_simple',       @_ ); }
sub pipe_pressure_from_thickness         { return Math::RiceMath::Pressure::call_function( 'pipe_pressure_from_thickness',         @_ ); }
sub pipe_thickness_with_allowances       { return Math::RiceMath::Pressure::call_function( 'pipe_thickness_with_allowances',       @_ ); }
sub pipe_order_thickness                 { return Math::RiceMath::Pressure::call_function( 'pipe_order_thickness',                 @_ ); }
sub pipe_bending_stress                  { return Math::RiceMath::Pressure::call_function( 'pipe_bending_stress',                  @_ ); }
sub pipe_torsion_stress                  { return Math::RiceMath::Pressure::call_function( 'pipe_torsion_stress',                  @_ ); }
sub pipe_displacement_stress             { return Math::RiceMath::Pressure::call_function( 'pipe_displacement_stress',             @_ ); }
sub pipe_sustained_stress                { return Math::RiceMath::Pressure::call_function( 'pipe_sustained_stress',                @_ ); }
sub pipe_sustained_check                 { return Math::RiceMath::Pressure::call_function( 'pipe_sustained_check',                 @_ ); }
sub saddle_bending_moments               { return Math::RiceMath::Pressure::call_function( 'saddle_bending_moments',               @_ ); }
sub saddle_longitudinal_stress           { return Math::RiceMath::Pressure::call_function( 'saddle_longitudinal_stress',           @_ ); }
sub saddle_shear_stress                  { return Math::RiceMath::Pressure::call_function( 'saddle_shear_stress',                  @_ ); }

our @NAMES =
    qw(thin_wall_membrane_stresses thin_wall_required_thickness lame_radial_stress lame_hoop_stress thick_cylinder_axial_stress lame_radial_displacement thick_cylinder_bore_check thick_sphere_stresses compound_cylinder_interface_pressure compound_cylinder_stresses cylinder_thickness_hoop cylinder_pressure_hoop cylinder_thickness_axial cylinder_pressure_axial sphere_thickness sphere_pressure ellipsoidal_head_stresses ellipsoidal_head_thickness ellipsoidal_head_pressure conical_shell_stresses conical_shell_thickness conical_shell_pressure flat_circular_cover_thickness flat_circular_cover_pressure opening_area_balance flange_bolt_loads external_collapse_long external_collapse_finite external_collapse external_strain_factor largest_unsupported_length autofrettage_pressure autofrettage_residual_stresses full_yield_pressure thick_cylinder_thermal_stress pipe_pressure_thickness pipe_pressure_thickness_simple pipe_pressure_from_thickness pipe_thickness_with_allowances pipe_order_thickness pipe_bending_stress pipe_torsion_stress pipe_displacement_stress pipe_sustained_stress pipe_sustained_check saddle_bending_moments saddle_longitudinal_stress saddle_shear_stress);

1;
