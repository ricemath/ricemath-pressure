--  The names of the functions that this library has, as in the C header and the Rust crate.

package Ricemath_Pressure.Catalog is

   --  The base names of the functions of this library, separated by one space. A function
   --  that has a _u or a _propagate form is listed once.
   Implemented : constant String :=
     "lame_radial_stress lame_hoop_stress thick_sphere_stresses";

end Ricemath_Pressure.Catalog;
