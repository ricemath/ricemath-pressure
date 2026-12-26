--  The names of the functions that this library has, as in the C header and the Rust crate.

package Ricemath_Pressure.Catalog is

   --  The full names of the functions of this library, separated by one space: the plain
   --  call and each _u and _propagate form that exists. The _batch forms are not in Ada
   --  (use a loop); the functions of the settings are not listed here.
   Implemented : constant String :=
     "autofrettage_pressure autofrettage_pressure_propagate autofrettage_pressure_u"
     & " autofrettage_residual_stresses autofrettage_residual_stresses_propagate"
     & " autofrettage_residual_stresses_u compound_cylinder_interface_pressure"
     & " compound_cylinder_interface_pressure_propagate"
     & " compound_cylinder_interface_pressure_u compound_cylinder_stresses"
     & " compound_cylinder_stresses_propagate compound_cylinder_stresses_u"
     & " external_collapse external_collapse_finite external_collapse_finite_propagate"
     & " external_collapse_finite_u external_collapse_long"
     & " external_collapse_long_propagate external_collapse_long_u external_strain_factor"
     & " external_strain_factor_propagate external_strain_factor_u full_yield_pressure"
     & " full_yield_pressure_propagate full_yield_pressure_u lame_hoop_stress"
     & " lame_hoop_stress_propagate lame_hoop_stress_u lame_radial_displacement"
     & " lame_radial_displacement_propagate lame_radial_displacement_u lame_radial_stress"
     & " lame_radial_stress_propagate lame_radial_stress_u largest_unsupported_length"
     & " pipe_bending_stress pipe_bending_stress_propagate pipe_bending_stress_u"
     & " pipe_displacement_stress pipe_displacement_stress_propagate"
     & " pipe_displacement_stress_u pipe_order_thickness pipe_order_thickness_propagate"
     & " pipe_order_thickness_u pipe_pressure_from_thickness"
     & " pipe_pressure_from_thickness_propagate pipe_pressure_from_thickness_u"
     & " pipe_pressure_thickness pipe_pressure_thickness_propagate"
     & " pipe_pressure_thickness_simple pipe_pressure_thickness_simple_propagate"
     & " pipe_pressure_thickness_simple_u pipe_pressure_thickness_u pipe_sustained_check"
     & " pipe_sustained_check_propagate pipe_sustained_check_u pipe_sustained_stress"
     & " pipe_sustained_stress_propagate pipe_sustained_stress_u"
     & " pipe_thickness_with_allowances pipe_thickness_with_allowances_propagate"
     & " pipe_thickness_with_allowances_u pipe_torsion_stress"
     & " pipe_torsion_stress_propagate pipe_torsion_stress_u saddle_bending_moments"
     & " saddle_bending_moments_propagate saddle_bending_moments_u"
     & " saddle_longitudinal_stress saddle_longitudinal_stress_propagate"
     & " saddle_longitudinal_stress_u saddle_shear_stress saddle_shear_stress_propagate"
     & " saddle_shear_stress_u thick_cylinder_axial_stress"
     & " thick_cylinder_axial_stress_propagate thick_cylinder_axial_stress_u"
     & " thick_cylinder_bore_check thick_cylinder_bore_check_propagate"
     & " thick_cylinder_bore_check_u thick_cylinder_thermal_stress"
     & " thick_cylinder_thermal_stress_propagate thick_cylinder_thermal_stress_u"
     & " thick_sphere_stresses thick_sphere_stresses_propagate thick_sphere_stresses_u"
     & " thin_wall_membrane_stresses thin_wall_membrane_stresses_propagate"
     & " thin_wall_membrane_stresses_u thin_wall_required_thickness"
     & " thin_wall_required_thickness_propagate thin_wall_required_thickness_u";

end Ricemath_Pressure.Catalog;
