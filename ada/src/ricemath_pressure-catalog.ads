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
     & " external_strain_factor";

end Ricemath_Pressure.Catalog;
