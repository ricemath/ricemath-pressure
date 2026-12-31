# In plain words, part 1

The website shows each text on the page of its function. The formulas, units and limits are in
[functions.md](../functions.md).

### lame_radial_stress

**In plain words:** Tells you how hard the wall of a thick pipe or tank is pushed or pulled straight through its thickness, at one chosen depth in the wall. Use it to see how the squeeze fades from the inside face to the outside face.

**How it fits:** Call alongside [`lame_hoop_stress`](../functions.md#lame_hoop_stress) at the same radius. Use [`thick_cylinder_bore_check`](../functions.md#thick_cylinder_bore_check) for a combined check at the inner face. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### lame_hoop_stress

**In plain words:** Tells you how hard the wall of a thick pipe is stretched around its circle, at one chosen depth in the wall. Use it to find where a pressurised tube is most likely to split along its length.

**How it fits:** Call alongside [`lame_radial_stress`](../functions.md#lame_radial_stress) at the same radius. Use [`thick_cylinder_bore_check`](../functions.md#thick_cylinder_bore_check) for a combined check at the inner face. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### thick_cylinder_axial_stress

**In plain words:** Gives the pull along the length of a thick tube. It is the same at every depth in the wall. Use it for a tube with closed ends, open ends or a tube held between rigid walls.

**How it fits:** Use with [`lame_hoop_stress`](../functions.md#lame_hoop_stress) and [`lame_radial_stress`](../functions.md#lame_radial_stress) to describe all wall stress directions for the chosen end condition. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### lame_radial_displacement

**In plain words:** Tells you how far the wall of a thick tube moves outward or inward at one depth when the pressure changes. Use it to see how much a pressurised tube swells, for example to fit a sleeve on it.

**How it fits:** Use alongside [`lame_hoop_stress`](../functions.md#lame_hoop_stress) when wall movement matters. Use [`compound_cylinder_interface_pressure`](../functions.md#compound_cylinder_interface_pressure) when interference between tubes sets the contact pressure. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### thin_wall_required_thickness

**In plain words:** Finds how thick a thin tank or pipe wall must be to hold a given pressure with a stress you allow. Use it for a first size of a boiler drum or a gas bottle. A thick wall needs a better method.

**How it fits:** Use this first for a thin-wall estimate, then check stresses with [`thin_wall_membrane_stresses`](../functions.md#thin_wall_membrane_stresses). For a thick cylinder, use [`cylinder_thickness_hoop`](../functions.md#cylinder_thickness_hoop) instead. The model uses [membrane stress](https://en.wikipedia.org/wiki/Membrane_stress).

### compound_cylinder_interface_pressure

**In plain words:** Gives the squeeze between two tubes when one is pressed over the other and is a little too tight. Use it to size a shrink fit, such as a steel sleeve heated and slid over a barrel.

**How it fits:** Inspect the contact pressure first, then use [`compound_cylinder_stresses`](../functions.md#compound_cylinder_stresses) for the wall stresses from the same fit. The model uses [interference fitting](https://en.wikipedia.org/wiki/Interference_fit).

### thin_wall_membrane_stresses

**In plain words:** Gives the pull in a thin wall around its circle, along its length and through its thickness. Use it for a quick check of a thin pipe or ball. It also shows how big the error gets when the wall is thick.

**How it fits:** Check the wall chosen by [`thin_wall_required_thickness`](../functions.md#thin_wall_required_thickness); use [`lame_hoop_stress`](../functions.md#lame_hoop_stress) for a thick cylindrical wall. The model uses [membrane stress](https://en.wikipedia.org/wiki/Membrane_stress).

### thick_sphere_stresses

**In plain words:** Gives the squeeze through the wall and the pull around it, at one depth, for a hollow ball under pressure on the inside or the outside. Use it for a thick diving ball or a pressure sphere.

**How it fits:** Use after [`sphere_thickness`](../functions.md#sphere_thickness) to inspect stress through a spherical wall. Use [`lame_hoop_stress`](../functions.md#lame_hoop_stress) for a cylinder instead. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### thick_cylinder_bore_check

**In plain words:** Checks the inside face of a thick tube, where the stress is usually highest. It gives the stresses there, two combined stress numbers and a safety factor against yield. Use it as a quick pass or fail for a gun barrel or a hydraulic cylinder.

**How it fits:** Use after selecting a wall with [`cylinder_thickness_hoop`](../functions.md#cylinder_thickness_hoop). It combines the stress components that [`lame_hoop_stress`](../functions.md#lame_hoop_stress) and [`lame_radial_stress`](../functions.md#lame_radial_stress) give separately. The model uses [von Mises and Tresca yield criteria](https://en.wikipedia.org/wiki/Yield_surface).

### compound_cylinder_stresses

**In plain words:** Gives the squeeze through the wall and the pull around it, at one depth, for a tube with a shrink-fitted sleeve. Use it to see how the fit and the inner pressure together load a built-up barrel. It needs one material.

**How it fits:** Use after [`compound_cylinder_interface_pressure`](../functions.md#compound_cylinder_interface_pressure) when the fit pressure alone is insufficient. Use [`lame_hoop_stress`](../functions.md#lame_hoop_stress) for a cylinder without a fitted sleeve. The model uses [superposition](https://en.wikipedia.org/wiki/Superposition_principle).

### external_collapse_long

**In plain words:** Tells you what outside pressure crushes a long thin tube by buckling. Use it for a long pipe under water or a long vacuum line. A dent or a rough shape makes the real value lower.

**How it fits:** Compare with [`external_collapse_finite`](../functions.md#external_collapse_finite), or call [`external_collapse`](../functions.md#external_collapse) to select between the two models. The model uses [elastic buckling](https://en.wikipedia.org/wiki/Buckling).

### external_collapse_finite

**In plain words:** Tells you what outside pressure crushes a thin tube of a given length by buckling, when end rings help to hold its shape. Use it for a submarine hull between rings. It fails for very short tubes.

**How it fits:** Compare with [`external_collapse_long`](../functions.md#external_collapse_long), or call [`external_collapse`](../functions.md#external_collapse) to select between the two models. The model uses [elastic buckling](https://en.wikipedia.org/wiki/Buckling).

### external_collapse

**In plain words:** Gives the outside pressure that crushes a thin tube, using the better of the long tube and the short tube answers. It also says which one governs. Use it when you do not know if your tube counts as long.

**How it fits:** Use in place of separate calls to [`external_collapse_long`](../functions.md#external_collapse_long) and [`external_collapse_finite`](../functions.md#external_collapse_finite). Use [`largest_unsupported_length`](../functions.md#largest_unsupported_length) when support spacing is the unknown. The model uses [elastic buckling](https://en.wikipedia.org/wiki/Buckling).

### external_strain_factor

**In plain words:** Gives the stretch around the tube, as a plain ratio, at the moment it crushes under outside pressure. Use it to compare designs of different stiffness. It is a derived number, not a value from a design chart.

**How it fits:** Use alongside [`external_collapse`](../functions.md#external_collapse) to express collapse as a strain factor instead of a pressure. The model uses [elastic buckling](https://en.wikipedia.org/wiki/Buckling).

### largest_unsupported_length

**In plain words:** Finds the longest stretch of thin tube that can go without a stiffening ring and still carry a given outside pressure with a safety margin. Use it to space the rings of a pressure hull or a vacuum pipe.

**How it fits:** Use instead of [`external_collapse`](../functions.md#external_collapse) when the applied pressure is known and support spacing is sought. The model uses [elastic buckling](https://en.wikipedia.org/wiki/Buckling).

### autofrettage_pressure

**In plain words:** Gives the pressure that pushes the inner part of a thick tube past its yield point, up to a radius you choose. Use it to plan the pre-stressing of a gun barrel or a high pressure tube.

**How it fits:** Choose the plastic-zone radius, then inspect [`autofrettage_residual_stresses`](../functions.md#autofrettage_residual_stresses) for that radius. Compare with [`full_yield_pressure`](../functions.md#full_yield_pressure) for the ideal full-wall yield limit. The model uses [autofrettage](https://en.wikipedia.org/wiki/Autofrettage).

### full_yield_pressure

**In plain words:** Gives the pressure at which the whole wall of a thick tube has yielded. It is the limit of an ideal metal, not the real bursting pressure. Use it as an upper bound when you plan to pre-stress a tube.

**How it fits:** Compare with [`autofrettage_pressure`](../functions.md#autofrettage_pressure) to distinguish partial-wall yielding from full-wall yielding. The model uses [perfect plasticity](https://en.wikipedia.org/wiki/Plasticity_(physics)).

### autofrettage_residual_stresses

**In plain words:** Gives the stresses left in a thick tube at one depth after it was pressed past yield and then relieved. Use it to see the helpful compression on the inside face. It also warns when the bore yields again on release.

**How it fits:** Use the same plastic-zone radius and yield criterion as [`autofrettage_pressure`](../functions.md#autofrettage_pressure). Use [`thick_cylinder_bore_check`](../functions.md#thick_cylinder_bore_check) for a separate elastic pressure-load check. The model uses [autofrettage](https://en.wikipedia.org/wiki/Autofrettage).

### thick_cylinder_thermal_stress

**In plain words:** Gives the stresses at one depth of a long thick tube when the inside and the outside have different steady temperatures. Use it for a hot steam pipe or a cooled barrel, where the heat flow itself loads the wall.

**How it fits:** Use alongside [`lame_hoop_stress`](../functions.md#lame_hoop_stress) and [`thick_cylinder_axial_stress`](../functions.md#thick_cylinder_axial_stress) to examine the separate temperature and pressure load cases. The model uses [thermoelasticity](https://en.wikipedia.org/wiki/Thermoelasticity).

### pipe_pressure_thickness

**In plain words:** Finds the wall thickness a straight pipe needs for a given inner pressure, from its outer width and the stress you allow. Use it to pick a pipe size for a water or gas line. It is an aid, not a code proof.

**How it fits:** Pass its wall to [`pipe_thickness_with_allowances`](../functions.md#pipe_thickness_with_allowances), then to [`pipe_order_thickness`](../functions.md#pipe_order_thickness). Use [`pipe_pressure_from_thickness`](../functions.md#pipe_pressure_from_thickness) for the inverse pressure calculation. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### pipe_pressure_thickness_simple

**In plain words:** Finds the pipe wall thickness with the quick rule of thumb. It gives a slightly thicker wall than the exact method. Use it for a fast estimate on the back of an envelope.

**How it fits:** Use as a quick alternative to [`pipe_pressure_thickness`](../functions.md#pipe_pressure_thickness), then apply [`pipe_thickness_with_allowances`](../functions.md#pipe_thickness_with_allowances) and [`pipe_order_thickness`](../functions.md#pipe_order_thickness). The model uses [thin-wall membrane stress](https://en.wikipedia.org/wiki/Membrane_stress).

### pipe_pressure_from_thickness

**In plain words:** Tells you what inner pressure a straight pipe of a given outer width and wall thickness can carry for the stress you allow. Use it to rate an existing pipe. It is the reverse of the thickness method.

**How it fits:** Use in place of [`pipe_pressure_thickness`](../functions.md#pipe_pressure_thickness) when the wall is known. Supply the wall available to carry pressure after accounting for expected losses. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### pipe_thickness_with_allowances

**In plain words:** Adds a margin to a pipe wall for the metal that rust, wear or thread cutting will take away over time. Use it after you found the thickness the pressure needs, to know the wall you must have at the start.

**How it fits:** Pass in the wall from [`pipe_pressure_thickness`](../functions.md#pipe_pressure_thickness), then send the result to [`pipe_order_thickness`](../functions.md#pipe_order_thickness). The model uses [engineering allowance](https://en.wikipedia.org/wiki/Engineering_tolerance).

### pipe_order_thickness

**In plain words:** Gives the wall thickness to put on the order so that, even at the thinnest wall the mill may deliver, the pipe is still thick enough. Use it when you buy pipe from a mill that allows a percentage under size.

**How it fits:** Call after [`pipe_thickness_with_allowances`](../functions.md#pipe_thickness_with_allowances) to account for the permitted mill shortfall. The model uses [engineering tolerance](https://en.wikipedia.org/wiki/Engineering_tolerance).

### pipe_bending_stress

**In plain words:** Gives the bending stress in a pipe from the sideways and the up and down moments on it. Use it for a pipe that carries its own weight over a span. You supply the stress boosting factors yourself.

**How it fits:** Pass the bending result to [`pipe_displacement_stress`](../functions.md#pipe_displacement_stress) with the torsion result from [`pipe_torsion_stress`](../functions.md#pipe_torsion_stress). Use [`pipe_sustained_stress`](../functions.md#pipe_sustained_stress) for the sustained-load combination. The model uses [beam bending](https://en.wikipedia.org/wiki/Bending).

### pipe_torsion_stress

**In plain words:** Gives the twisting stress in a pipe from the twisting moment on it. Use it for a pipe run that is turned by a heavy valve handle or by an offset load. The sign of the moment is kept.

**How it fits:** Pass its result to [`pipe_displacement_stress`](../functions.md#pipe_displacement_stress) alongside [`pipe_bending_stress`](../functions.md#pipe_bending_stress). The model uses [torsion](https://en.wikipedia.org/wiki/Torsion_(mechanics)).

### pipe_displacement_stress

**In plain words:** Combines pull, bending and twisting stresses of a pipe into one number. Use it to judge the stress swing that comes from heat growth or from a support that moves. It is twice the largest shear in the material.

**How it fits:** Combine [`pipe_bending_stress`](../functions.md#pipe_bending_stress) and [`pipe_torsion_stress`](../functions.md#pipe_torsion_stress) with the axial displacement stress that you supply. Use [`pipe_sustained_stress`](../functions.md#pipe_sustained_stress) for sustained loads instead. The model uses [maximum shear stress criterion](https://en.wikipedia.org/wiki/Yield_surface).

### pipe_sustained_stress

**In plain words:** Gives the long term stress in a pipe section from the pressure, the weight and the loads that stay on it. It adds the pull, the bending and the twisting. Use it to check a pipe that holds its weight day after day.

**How it fits:** Pass this result to [`pipe_sustained_check`](../functions.md#pipe_sustained_check). Use [`pipe_displacement_stress`](../functions.md#pipe_displacement_stress) for the separate displacement load case. The model uses [maximum shear stress criterion](https://en.wikipedia.org/wiki/Yield_surface).

### pipe_sustained_check

**In plain words:** Compares the long term stress of a pipe with the stress you allow. It gives the ratio and the spare margin. Use it as the last step of a pipe check: a ratio below one means the pipe passes.

**How it fits:** Compare the result of [`pipe_sustained_stress`](../functions.md#pipe_sustained_stress) with the allowed sustained stress that you supply. The model uses [stress comparison](https://en.wikipedia.org/wiki/Stress_(mechanics)).

### saddle_bending_moments

**In plain words:** Gives the bending moments in a horizontal tank that rests on two saddles, once at the middle and once at a saddle. It counts the weight of the liquid and the heads. Use it to place the saddles of a storage vessel.

**How it fits:** Pass the moment at the section of interest to [`saddle_longitudinal_stress`](../functions.md#saddle_longitudinal_stress). Supply a separate shear force for [`saddle_shear_stress`](../functions.md#saddle_shear_stress). The model uses [beam bending](https://en.wikipedia.org/wiki/Bending).

### saddle_longitudinal_stress

**In plain words:** Gives the bending stress along the shell of a tank at a chosen section, from the moment there. Use it with the moments over the saddles. You give a factor that covers a shell that may lose its round shape.

**How it fits:** Use a moment from [`saddle_bending_moments`](../functions.md#saddle_bending_moments) and a shell factor that you supply. Check shear separately with [`saddle_shear_stress`](../functions.md#saddle_shear_stress). The model uses [beam bending](https://en.wikipedia.org/wiki/Bending).

### saddle_shear_stress

**In plain words:** Gives the largest sliding stress in the wall of a round tank near a support, from the shear force there. Use it to check that the wall does not tear near a saddle. It assumes the shell keeps its round shape.

**How it fits:** Use alongside [`saddle_longitudinal_stress`](../functions.md#saddle_longitudinal_stress) for a separate shear check. Its shear force is an input from your load analysis, not an output of [`saddle_bending_moments`](../functions.md#saddle_bending_moments). The model uses [shear stress](https://en.wikipedia.org/wiki/Shear_stress).

### cylinder_thickness_hoop

**In plain words:** Finds the wall thickness a pressure tube needs so that the stretch around the circle stays within the allowed stress, with a weld quality factor. Use it to size a boiler shell or an air receiver. It leaves out the rust margin.

**How it fits:** Use [`cylinder_pressure_hoop`](../functions.md#cylinder_pressure_hoop) for the reverse question when the wall thickness is known. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### cylinder_pressure_hoop

**In plain words:** Tells you what pressure a tube of a given inside radius and wall can hold against splitting along its length. Use it to rate a tank that already exists. It is the reverse of the hoop thickness method.

**How it fits:** Use after [`cylinder_thickness_hoop`](../functions.md#cylinder_thickness_hoop) to check a chosen wall, or use it directly to rate an existing wall. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### cylinder_thickness_axial

**In plain words:** Finds the wall thickness a closed tube needs so that the pull along its length stays within the allowed stress. Use it as a second check next to the hoop result, for tubes with capped ends. It leaves out the rust margin.

**How it fits:** Use [`cylinder_pressure_axial`](../functions.md#cylinder_pressure_axial) for the reverse question when the wall thickness is known. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### cylinder_pressure_axial

**In plain words:** Tells you what pressure a closed tube can hold before the pull along its length reaches the allowed stress. Use it to rate a capped tank in that direction. It is the reverse of the axial thickness method.

**How it fits:** Use after [`cylinder_thickness_axial`](../functions.md#cylinder_thickness_axial) to check a chosen wall, or use it directly to rate an existing wall. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### sphere_thickness

**In plain words:** Finds the wall thickness of a ball shaped tank or a half ball end, for a given pressure and allowed stress. Use it to size a gas storage sphere or a domed end cap. It leaves out the rust margin.

**How it fits:** Use [`sphere_pressure`](../functions.md#sphere_pressure) for the reverse question when the wall thickness is known. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### sphere_pressure

**In plain words:** Tells you what pressure a ball shaped tank of a given inside radius and wall can hold. Use it to rate a sphere that already exists. It is the reverse of the sphere thickness method.

**How it fits:** Use after [`sphere_thickness`](../functions.md#sphere_thickness) to check a chosen wall, or use it directly to rate an existing wall. The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### ellipsoidal_head_stresses

**In plain words:** Gives the stresses in the egg shaped end of a tank, at the top of the dome and at the rim where it meets the tube. Use it to see where the dome is loaded most. A negative number means squeeze.

**How it fits:** Inspect a wall chosen with [`ellipsoidal_head_thickness`](../functions.md#ellipsoidal_head_thickness). Use [`ellipsoidal_head_pressure`](../functions.md#ellipsoidal_head_pressure) when the desired result is a pressure for a fixed wall. The model uses [membrane stress](https://en.wikipedia.org/wiki/Membrane_stress).

### ellipsoidal_head_thickness

**In plain words:** Finds the wall thickness of an egg shaped tank end so that its largest stress stays within the allowed stress. Use it to size the dished end of a pressure vessel. It leaves out the bending at the joint.

**How it fits:** Use [`ellipsoidal_head_pressure`](../functions.md#ellipsoidal_head_pressure) for the reverse question when the wall thickness is known. Inspect the stresses with [`ellipsoidal_head_stresses`](../functions.md#ellipsoidal_head_stresses). The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### ellipsoidal_head_pressure

**In plain words:** Tells you what pressure an egg shaped tank end of a given wall can hold. Use it to rate a dished end that already exists. It is the reverse of the head thickness method.

**How it fits:** Use after [`ellipsoidal_head_thickness`](../functions.md#ellipsoidal_head_thickness) to check a chosen wall, or use it directly to rate an existing wall. Inspect the stresses with [`ellipsoidal_head_stresses`](../functions.md#ellipsoidal_head_stresses). The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### conical_shell_stresses

**In plain words:** Gives the stresses in the wall of a cone shaped section under inner pressure, around the cone and along its slope. Use it for a tapered transition between two pipe sizes or a funnel shaped bottom. Bending at the joint is left out.

**How it fits:** Inspect a wall chosen with [`conical_shell_thickness`](../functions.md#conical_shell_thickness). Use [`conical_shell_pressure`](../functions.md#conical_shell_pressure) when the desired result is a pressure for a fixed wall. The model uses [membrane stress](https://en.wikipedia.org/wiki/Membrane_stress).

### conical_shell_thickness

**In plain words:** Finds the wall thickness of a cone shaped section so that the stress around it stays within the allowed stress. Use it to size a funnel bottom or a pipe reducer. A steeper cone needs a thicker wall.

**How it fits:** Use [`conical_shell_pressure`](../functions.md#conical_shell_pressure) for the reverse question when the wall thickness is known. Inspect the stresses with [`conical_shell_stresses`](../functions.md#conical_shell_stresses). The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### conical_shell_pressure

**In plain words:** Tells you what pressure a cone shaped section of a given wall can hold. Use it to rate a reducer or a funnel that already exists. It is the reverse of the cone thickness method.

**How it fits:** Use after [`conical_shell_thickness`](../functions.md#conical_shell_thickness) to check a chosen wall, or use it directly to rate an existing wall. Inspect the stresses with [`conical_shell_stresses`](../functions.md#conical_shell_stresses). The model uses [linear elasticity](https://en.wikipedia.org/wiki/Linear_elasticity).

### flat_circular_cover_thickness

**In plain words:** Finds how thick a flat round lid must be to hold a given pressure. It handles a lid that is clamped at the rim and a lid that can turn at the rim. Use it for a blind flange or a tank hatch.

**How it fits:** Use [`flat_circular_cover_pressure`](../functions.md#flat_circular_cover_pressure) for the reverse question when the wall thickness is known. The model uses [plate bending](https://en.wikipedia.org/wiki/Plate_theory).

### flat_circular_cover_pressure

**In plain words:** Tells you what pressure a flat round lid of a given thickness can hold, for a clamped rim or a rim that can turn. Use it to rate a hatch that already exists. It is the reverse of the lid thickness method.

**How it fits:** Use after [`flat_circular_cover_thickness`](../functions.md#flat_circular_cover_thickness) to check a chosen wall, or use it directly to rate an existing wall. The model uses [plate bending](https://en.wikipedia.org/wiki/Plate_theory).

### opening_area_balance

**In plain words:** Checks whether a hole cut in a tank shell is made up for by the extra metal near it, in the shell, the nozzle and added pads. It gives the lost, spare and missing area. Use it when you add a nozzle.

**How it fits:** Use the required shell thickness from [`cylinder_thickness_hoop`](../functions.md#cylinder_thickness_hoop) and supply the nozzle dimensions separately. Use [`flange_bolt_loads`](../functions.md#flange_bolt_loads) for the separate bolt-load question. The model uses [area replacement for a pressure vessel opening](https://en.wikipedia.org/wiki/Pressure_vessel).

### flange_bolt_loads

**In plain words:** Gives the bolt force a gasketed flange needs, once when it is under pressure and once when the gasket is first squeezed. It takes the larger and gives the bolt area. Use it to choose the number and size of bolts.

**How it fits:** Use alongside [`opening_area_balance`](../functions.md#opening_area_balance) when a connection needs both an opening check and a bolt-load check. Neither result supplies the other call’s inputs. The model uses [force balance](https://en.wikipedia.org/wiki/Statics).

