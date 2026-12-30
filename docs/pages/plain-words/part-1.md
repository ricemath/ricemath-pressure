# In plain words, part 1

The website shows each text on the page of its function. The formulas, units and limits are in
[functions.md](../functions.md).

### lame_radial_stress

**In plain words:** Tells you how hard the wall of a thick pipe or tank is pushed or pulled straight through its thickness, at one chosen depth in the wall. Use it to see how the squeeze fades from the inside face to the outside face.

### lame_hoop_stress

**In plain words:** Tells you how hard the wall of a thick pipe is stretched around its circle, at one chosen depth in the wall. Use it to find where a pressurised tube is most likely to split along its length.

### thick_cylinder_axial_stress

**In plain words:** Gives the pull along the length of a thick tube. It is the same at every depth in the wall. Use it for a tube with closed ends, open ends or a tube held between rigid walls.

### lame_radial_displacement

**In plain words:** Tells you how far the wall of a thick tube moves outward or inward at one depth when the pressure changes. Use it to see how much a pressurised tube swells, for example to fit a sleeve on it.

### thin_wall_required_thickness

**In plain words:** Finds how thick a thin tank or pipe wall must be to hold a given pressure with a stress you allow. Use it for a first size of a boiler drum or a gas bottle. A thick wall needs a better method.

### compound_cylinder_interface_pressure

**In plain words:** Gives the squeeze between two tubes when one is pressed over the other and is a little too tight. Use it to size a shrink fit, such as a steel sleeve heated and slid over a barrel.

### thin_wall_membrane_stresses

**In plain words:** Gives the pull in a thin wall around its circle, along its length and through its thickness. Use it for a quick check of a thin pipe or ball. It also shows how big the error gets when the wall is thick.

### thick_sphere_stresses

**In plain words:** Gives the squeeze through the wall and the pull around it, at one depth, for a hollow ball under pressure on the inside or the outside. Use it for a thick diving ball or a pressure sphere.

### thick_cylinder_bore_check

**In plain words:** Checks the inside face of a thick tube, where the stress is usually highest. It gives the stresses there, two combined stress numbers and a safety factor against yield. Use it as a quick pass or fail for a gun barrel or a hydraulic cylinder.

### compound_cylinder_stresses

**In plain words:** Gives the squeeze through the wall and the pull around it, at one depth, for a tube with a shrink-fitted sleeve. Use it to see how the fit and the inner pressure together load a built-up barrel. It needs one material.

### external_collapse_long

**In plain words:** Tells you what outside pressure crushes a long thin tube by buckling. Use it for a long pipe under water or a long vacuum line. A dent or a rough shape makes the real value lower.

### external_collapse_finite

**In plain words:** Tells you what outside pressure crushes a thin tube of a given length by buckling, when end rings help to hold its shape. Use it for a submarine hull between rings. It fails for very short tubes.

### external_collapse

**In plain words:** Gives the outside pressure that crushes a thin tube, using the better of the long tube and the short tube answers. It also says which one governs. Use it when you do not know if your tube counts as long.

### external_strain_factor

**In plain words:** Gives the stretch around the tube, as a plain ratio, at the moment it crushes under outside pressure. Use it to compare designs of different stiffness. It is a derived number, not a value from a design chart.

### largest_unsupported_length

**In plain words:** Finds the longest stretch of thin tube that can go without a stiffening ring and still carry a given outside pressure with a safety margin. Use it to space the rings of a pressure hull or a vacuum pipe.

### autofrettage_pressure

**In plain words:** Gives the pressure that pushes the inner part of a thick tube past its yield point, up to a radius you choose. Use it to plan the pre-stressing of a gun barrel or a high pressure tube.

### full_yield_pressure

**In plain words:** Gives the pressure at which the whole wall of a thick tube has yielded. It is the limit of an ideal metal, not the real bursting pressure. Use it as an upper bound when you plan to pre-stress a tube.

### autofrettage_residual_stresses

**In plain words:** Gives the stresses left in a thick tube at one depth after it was pressed past yield and then relieved. Use it to see the helpful compression on the inside face. It also warns when the bore yields again on release.

### thick_cylinder_thermal_stress

**In plain words:** Gives the stresses at one depth of a long thick tube when the inside and the outside have different steady temperatures. Use it for a hot steam pipe or a cooled barrel, where the heat flow itself loads the wall.

### pipe_pressure_thickness

**In plain words:** Finds the wall thickness a straight pipe needs for a given inner pressure, from its outer width and the stress you allow. Use it to pick a pipe size for a water or gas line. It is an aid, not a code proof.

### pipe_pressure_thickness_simple

**In plain words:** Finds the pipe wall thickness with the quick rule of thumb. It gives a slightly thicker wall than the exact method. Use it for a fast estimate on the back of an envelope.

### pipe_pressure_from_thickness

**In plain words:** Tells you what inner pressure a straight pipe of a given outer width and wall thickness can carry for the stress you allow. Use it to rate an existing pipe. It is the reverse of the thickness method.

### pipe_thickness_with_allowances

**In plain words:** Adds a margin to a pipe wall for the metal that rust, wear or thread cutting will take away over time. Use it after you found the thickness the pressure needs, to know the wall you must have at the start.

### pipe_order_thickness

**In plain words:** Gives the wall thickness to put on the order so that, even at the thinnest wall the mill may deliver, the pipe is still thick enough. Use it when you buy pipe from a mill that allows a percentage under size.

### pipe_bending_stress

**In plain words:** Gives the bending stress in a pipe from the sideways and the up and down moments on it. Use it for a pipe that carries its own weight over a span. You supply the stress boosting factors yourself.

### pipe_torsion_stress

**In plain words:** Gives the twisting stress in a pipe from the twisting moment on it. Use it for a pipe run that is turned by a heavy valve handle or by an offset load. The sign of the moment is kept.

### pipe_displacement_stress

**In plain words:** Combines pull, bending and twisting stresses of a pipe into one number. Use it to judge the stress swing that comes from heat growth or from a support that moves. It is twice the largest shear in the material.

### pipe_sustained_stress

**In plain words:** Gives the long term stress in a pipe section from the pressure, the weight and the loads that stay on it. It adds the pull, the bending and the twisting. Use it to check a pipe that holds its weight day after day.

### pipe_sustained_check

**In plain words:** Compares the long term stress of a pipe with the stress you allow. It gives the ratio and the spare margin. Use it as the last step of a pipe check: a ratio below one means the pipe passes.

### saddle_bending_moments

**In plain words:** Gives the bending moments in a horizontal tank that rests on two saddles, once at the middle and once at a saddle. It counts the weight of the liquid and the heads. Use it to place the saddles of a storage vessel.

### saddle_longitudinal_stress

**In plain words:** Gives the bending stress along the shell of a tank at a chosen section, from the moment there. Use it with the moments over the saddles. You give a factor that covers a shell that may lose its round shape.

### saddle_shear_stress

**In plain words:** Gives the largest sliding stress in the wall of a round tank near a support, from the shear force there. Use it to check that the wall does not tear near a saddle. It assumes the shell keeps its round shape.

### cylinder_thickness_hoop

**In plain words:** Finds the wall thickness a pressure tube needs so that the stretch around the circle stays within the allowed stress, with a weld quality factor. Use it to size a boiler shell or an air receiver. It leaves out the rust margin.

### cylinder_pressure_hoop

**In plain words:** Tells you what pressure a tube of a given inside radius and wall can hold against splitting along its length. Use it to rate a tank that already exists. It is the reverse of the hoop thickness method.

### cylinder_thickness_axial

**In plain words:** Finds the wall thickness a closed tube needs so that the pull along its length stays within the allowed stress. Use it as a second check next to the hoop result, for tubes with capped ends. It leaves out the rust margin.

### cylinder_pressure_axial

**In plain words:** Tells you what pressure a closed tube can hold before the pull along its length reaches the allowed stress. Use it to rate a capped tank in that direction. It is the reverse of the axial thickness method.

### sphere_thickness

**In plain words:** Finds the wall thickness of a ball shaped tank or a half ball end, for a given pressure and allowed stress. Use it to size a gas storage sphere or a domed end cap. It leaves out the rust margin.

### sphere_pressure

**In plain words:** Tells you what pressure a ball shaped tank of a given inside radius and wall can hold. Use it to rate a sphere that already exists. It is the reverse of the sphere thickness method.

### ellipsoidal_head_stresses

**In plain words:** Gives the stresses in the egg shaped end of a tank, at the top of the dome and at the rim where it meets the tube. Use it to see where the dome is loaded most. A negative number means squeeze.

### ellipsoidal_head_thickness

**In plain words:** Finds the wall thickness of an egg shaped tank end so that its largest stress stays within the allowed stress. Use it to size the dished end of a pressure vessel. It leaves out the bending at the joint.

### ellipsoidal_head_pressure

**In plain words:** Tells you what pressure an egg shaped tank end of a given wall can hold. Use it to rate a dished end that already exists. It is the reverse of the head thickness method.

### conical_shell_stresses

**In plain words:** Gives the stresses in the wall of a cone shaped section under inner pressure, around the cone and along its slope. Use it for a tapered transition between two pipe sizes or a funnel shaped bottom. Bending at the joint is left out.

### conical_shell_thickness

**In plain words:** Finds the wall thickness of a cone shaped section so that the stress around it stays within the allowed stress. Use it to size a funnel bottom or a pipe reducer. A steeper cone needs a thicker wall.

### conical_shell_pressure

**In plain words:** Tells you what pressure a cone shaped section of a given wall can hold. Use it to rate a reducer or a funnel that already exists. It is the reverse of the cone thickness method.

### flat_circular_cover_thickness

**In plain words:** Finds how thick a flat round lid must be to hold a given pressure. It handles a lid that is clamped at the rim and a lid that can turn at the rim. Use it for a blind flange or a tank hatch.

### flat_circular_cover_pressure

**In plain words:** Tells you what pressure a flat round lid of a given thickness can hold, for a clamped rim or a rim that can turn. Use it to rate a hatch that already exists. It is the reverse of the lid thickness method.

### opening_area_balance

**In plain words:** Checks whether a hole cut in a tank shell is made up for by the extra metal near it, in the shell, the nozzle and added pads. It gives the lost, spare and missing area. Use it when you add a nozzle.

### flange_bolt_loads

**In plain words:** Gives the bolt force a gasketed flange needs, once when it is under pressure and once when the gasket is first squeezed. It takes the larger and gives the bolt area. Use it to choose the number and size of bolts.
