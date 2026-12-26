% Written by tools/gen_r_functions.py. Do not edit.
\name{ricemath_pressure_functions}
\alias{ricemath_pressure_functions}
\alias{thin_wall_membrane_stresses}
\alias{thin_wall_required_thickness}
\alias{lame_radial_stress}
\alias{lame_hoop_stress}
\alias{thick_cylinder_axial_stress}
\alias{lame_radial_displacement}
\alias{thick_cylinder_bore_check}
\alias{thick_sphere_stresses}
\alias{compound_cylinder_interface_pressure}
\alias{compound_cylinder_stresses}
\alias{cylinder_thickness_hoop}
\alias{cylinder_pressure_hoop}
\alias{cylinder_thickness_axial}
\alias{cylinder_pressure_axial}
\alias{sphere_thickness}
\alias{sphere_pressure}
\alias{ellipsoidal_head_stresses}
\alias{ellipsoidal_head_thickness}
\alias{ellipsoidal_head_pressure}
\alias{conical_shell_stresses}
\alias{conical_shell_thickness}
\alias{conical_shell_pressure}
\alias{flat_circular_cover_thickness}
\alias{flat_circular_cover_pressure}
\alias{opening_area_balance}
\alias{flange_bolt_loads}
\alias{external_collapse_long}
\alias{external_collapse_finite}
\alias{external_collapse}
\alias{external_strain_factor}
\alias{largest_unsupported_length}
\alias{autofrettage_pressure}
\alias{autofrettage_residual_stresses}
\alias{full_yield_pressure}
\alias{thick_cylinder_thermal_stress}
\alias{pipe_pressure_thickness}
\alias{pipe_pressure_thickness_simple}
\alias{pipe_pressure_from_thickness}
\alias{pipe_thickness_with_allowances}
\alias{pipe_order_thickness}
\alias{pipe_bending_stress}
\alias{pipe_torsion_stress}
\alias{pipe_displacement_stress}
\alias{pipe_sustained_stress}
\alias{pipe_sustained_check}
\alias{saddle_bending_moments}
\alias{saddle_longitudinal_stress}
\alias{saddle_shear_stress}
\title{Formulas for vessels and pipes under pressure}
\description{Each function takes vectors in SI units and the arguments \code{std_dev}, \code{correlation} and
\code{settings}. See the user page r/README.md for the list with units.}
\usage{thin_wall_membrane_stresses(...)}
\arguments{\item{...}{The inputs of the function, as in the table of r/README.md.}}
\value{A numeric vector, a named list of vectors, or (with \code{std_dev}) uncertain results.}
