--  The names of the functions that this library has, as in the C header and the Rust crate.

package Ricemath_Pressure.Catalog is

   --  The base names of the functions of this library, separated by one space. A function
   --  that has a _u or a _propagate form is listed once.
   Implemented : constant String :=
     "lame_radial_stress lame_hoop_stress thick_sphere_stresses"
     & " thick_cylinder_axial_stress lame_radial_displacement thin_wall_required_thickness"
     & " compound_cylinder_interface_pressure thin_wall_membrane_stresses"
     & " thick_cylinder_bore_check compound_cylinder_stresses"
     & " external_collapse_long external_collapse_finite external_collapse"
     & " external_strain_factor cylinder_thickness_hoop cylinder_pressure_hoop"
     & " cylinder_thickness_axial cylinder_pressure_axial sphere_thickness sphere_pressure"
     & " ellipsoidal_head_stresses ellipsoidal_head_thickness ellipsoidal_head_pressure"
     & " conical_shell_stresses conical_shell_thickness conical_shell_pressure"
     & " flat_circular_cover_thickness flat_circular_cover_pressure opening_area_balance"
     & " flange_bolt_loads";

end Ricemath_Pressure.Catalog;
