package pressure

import "math"

var lameNames = []string{"p_i", "p_o", "r_i", "r_o", "r"}

func needFin(x float64, arg string) error {
	if math.IsNaN(x) || math.IsInf(x, 0) {
		return outOfRange(arg)
	}
	return nil
}

func needPos(x float64, arg string) error {
	if math.IsNaN(x) || math.IsInf(x, 0) || x <= 0 {
		return outOfRange(arg)
	}
	return nil
}

func needRadii(a, b float64) error {
	if err := needPos(a, "r_i"); err != nil {
		return err
	}
	if err := needPos(b, "r_o"); err != nil {
		return err
	}
	if !(a < b) {
		return outOfRange("r_o")
	}
	return nil
}

// lamePair gives radial and hoop stress at radius r of a wall a <= r <= b, with m = 2 (cylinder)
// or 3 (sphere). Inputs [p_i, p_o, a, b, r].
func lamePair(m int, v []float64) (eval, error) {
	if len(v) != 5 {
		return eval{}, outOfRange("values")
	}
	pi, po, a, b, r := v[0], v[1], v[2], v[3], v[4]
	if err := needFin(pi, "p_i"); err != nil {
		return eval{}, err
	}
	if err := needFin(po, "p_o"); err != nil {
		return eval{}, err
	}
	if err := needRadii(a, b); err != nil {
		return eval{}, err
	}
	if err := needFin(r, "r"); err != nil {
		return eval{}, err
	}
	if !(a <= r && r <= b) {
		return eval{}, outOfRange("r")
	}
	mf := float64(m)
	am, bm := math.Pow(a, mf), math.Pow(b, mf)
	// b^m - a^m as a product, so that a thin wall keeps its digits.
	d := (b - a) * (b*b + a*b + a*a)
	hoopWeight := 0.5 // the sphere hoop term has the exact weight 1/2
	if m == 2 {
		d = (b - a) * (b + a)
		hoopWeight = 1
	}
	k := math.Pow(a/r, mf) * bm
	n0 := pi*am - po*bm
	dp := pi - po
	am1, bm1 := math.Pow(a, mf-1), math.Pow(b, mf-1)
	dn0 := []float64{am, -bm, mf * pi * am1, -mf * po * bm1, 0}
	ddp := []float64{1, -1, 0, 0, 0}
	dk := []float64{0, 0, mf * k / a, mf * k / b, -mf * k / r}
	dd := []float64{0, 0, -mf * am1, mf * bm1, 0}
	w := []float64{-1, hoopWeight}
	e := eval{v: make([]float64, 2), g: [][]float64{make([]float64, 5), make([]float64, 5)}}
	for o := 0; o < 2; o++ {
		s := (n0 + w[o]*dp*k) / d
		e.v[o] = s
		for i := 0; i < 5; i++ {
			e.g[o][i] = (dn0[i]+w[o]*(ddp[i]*k+dp*dk[i]))/d - s*dd[i]/d
		}
	}
	return finiteEval(e, "r")
}

func evLame(m, idx int) func([]float64) (eval, error) {
	return func(v []float64) (eval, error) {
		e, err := lamePair(m, v)
		if err != nil {
			return eval{}, err
		}
		return eval{v: []float64{e.v[idx]}, g: [][]float64{e.g[idx]}}, nil
	}
}

func lameOne(m, idx int, v []float64) (float64, error) {
	e, err := evLame(m, idx)(v)
	if err != nil {
		return 0, err
	}
	return e.v[0], nil
}

func lameOneU(m, idx int, in []Measured) (Uncertain, error) {
	values, sd := measuredParts(in)
	p, err := propagateOne(lameNames, evLame(m, idx), 0, values, sd, nil)
	return p.Output, err
}

// LameRadialStress is the radial stress in Pa at radius r of a thick cylinder (Lame).
// Pressures in Pa, radii in m with 0 < rI < rO and rI <= r <= rO.
func LameRadialStress(pI, pO, rI, rO, r float64) (float64, error) {
	return lameOne(2, 0, []float64{pI, pO, rI, rO, r})
}

// LameRadialStressU is LameRadialStress with measured inputs.
func LameRadialStressU(pI, pO, rI, rO, r Measured) (Uncertain, error) {
	return lameOneU(2, 0, []Measured{pI, pO, rI, rO, r})
}

// LameRadialStressPropagate takes values, standard deviations and an optional correlation matrix
// (nil for none) and gives the output with its gradient.
func LameRadialStressPropagate(values, stdDevs []float64, correlation [][]float64) (Propagated, error) {
	return propagateOne(lameNames, evLame(2, 0), 0, values, stdDevs, correlation)
}

// LameHoopStress is the hoop stress in Pa at radius r of a thick cylinder (Lame).
func LameHoopStress(pI, pO, rI, rO, r float64) (float64, error) {
	return lameOne(2, 1, []float64{pI, pO, rI, rO, r})
}

// LameHoopStressU is LameHoopStress with measured inputs.
func LameHoopStressU(pI, pO, rI, rO, r Measured) (Uncertain, error) {
	return lameOneU(2, 1, []Measured{pI, pO, rI, rO, r})
}

// LameHoopStressPropagate is the Propagate form of LameHoopStress.
func LameHoopStressPropagate(values, stdDevs []float64, correlation [][]float64) (Propagated, error) {
	return propagateOne(lameNames, evLame(2, 1), 0, values, stdDevs, correlation)
}

// ThickSphere holds the radial and hoop stress of a thick sphere in Pa.
type ThickSphere struct{ Radial, Hoop float64 }

// ThickSphereU holds the radial and hoop stress of a thick sphere with standard deviations.
type ThickSphereU struct{ Radial, Hoop Uncertain }

// ThickSphereStresses gives the radial and hoop stress in Pa at radius r of a thick sphere (Lame).
func ThickSphereStresses(pI, pO, rI, rO, r float64) (ThickSphere, error) {
	e, err := lamePair(3, []float64{pI, pO, rI, rO, r})
	if err != nil {
		return ThickSphere{}, err
	}
	return ThickSphere{Radial: e.v[0], Hoop: e.v[1]}, nil
}

// ThickSphereStressesU is ThickSphereStresses with measured inputs.
func ThickSphereStressesU(pI, pO, rI, rO, r Measured) (ThickSphereU, error) {
	values, sd := measuredParts([]Measured{pI, pO, rI, rO, r})
	rad, err := propagateOne(lameNames, evLame(3, 0), 0, values, sd, nil)
	if err != nil {
		return ThickSphereU{}, err
	}
	hoop, err := propagateOne(lameNames, evLame(3, 1), 0, values, sd, nil)
	if err != nil {
		return ThickSphereU{}, err
	}
	return ThickSphereU{Radial: rad.Output, Hoop: hoop.Output}, nil
}

// ThickSphereStressesPropagate gives the radial and hoop output with their gradients.
func ThickSphereStressesPropagate(values, stdDevs []float64, correlation [][]float64) (radial, hoop Propagated, err error) {
	radial, err = propagateOne(lameNames, evLame(3, 0), 0, values, stdDevs, correlation)
	if err != nil {
		return radial, hoop, err
	}
	hoop, err = propagateOne(lameNames, evLame(3, 1), 0, values, stdDevs, correlation)
	return radial, hoop, err
}

// EndCondition tells how the ends of a cylinder carry the axial force.
type EndCondition int

// The end conditions: open (axial stress 0), closed, and plane strain (axial strain 0).
const (
	EndOpen EndCondition = iota
	EndClosed
	EndPlaneStrain
)

// Shape is the shape of a thin wall.
type Shape int

// The shapes: a long cylinder and a sphere.
const (
	ShapeCylinder Shape = iota
	ShapeSphere
)

func needNu(x float64) error {
	if math.IsNaN(x) || x < -1 || x > 0.5 {
		return outOfRange("nu")
	}
	return nil
}

// axial gives the axial stress and its gradient for [p_i, p_o, r_i, r_o, nu].
func axial(ends EndCondition, v []float64) (float64, []float64, error) {
	pi, po, a, b, nu := v[0], v[1], v[2], v[3], v[4]
	if err := needFin(pi, "p_i"); err != nil {
		return 0, nil, err
	}
	if err := needFin(po, "p_o"); err != nil {
		return 0, nil, err
	}
	if err := needRadii(a, b); err != nil {
		return 0, nil, err
	}
	if err := needNu(nu); err != nil {
		return 0, nil, err
	}
	d := (b - a) * (b + a)
	aa := (pi*a*a - po*b*b) / d
	da := []float64{a * a / d, -b * b / d, (2*pi*a + 2*a*aa) / d, (-2*po*b - 2*b*aa) / d, 0}
	switch ends {
	case EndOpen:
		return 0, make([]float64, 5), nil
	case EndClosed:
		return aa, da, nil
	}
	g := make([]float64, 5)
	for i := 0; i < 4; i++ {
		g[i] = 2 * nu * da[i]
	}
	g[4] = 2 * aa
	return nu * (2 * aa), g, nil
}

func evAxial(v []float64, ends EndCondition) (eval, error) {
	s, g, err := axial(ends, v)
	if err != nil {
		return eval{}, err
	}
	return finiteEval(eval{v: []float64{s}, g: [][]float64{g}}, "p_i")
}

func evDisp(v []float64, ends EndCondition) (eval, error) {
	pi, po, a, b, r, em, nu := v[0], v[1], v[2], v[3], v[4], v[5], v[6]
	if err := needPos(em, "E"); err != nil {
		return eval{}, err
	}
	pair, err := lamePair(2, []float64{pi, po, a, b, r})
	if err != nil {
		return eval{}, err
	}
	sz, dsz, err := axial(ends, []float64{pi, po, a, b, nu})
	if err != nil {
		return eval{}, err
	}
	sr, st := pair.v[0], pair.v[1]
	q := st - nu*(sr+sz)
	u := r * q / em
	g := make([]float64, 7)
	for i := 0; i < 4; i++ {
		g[i] = r * (pair.g[1][i] - nu*(pair.g[0][i]+dsz[i])) / em
	}
	dqr := pair.g[1][4] - nu*pair.g[0][4]
	g[4] = (q + r*dqr) / em
	g[5] = -u / em
	g[6] = r * (-(sr + sz) - nu*dsz[4]) / em
	return finiteEval(eval{v: []float64{u}, g: [][]float64{g}}, "r")
}

func evThickness(v []float64, shape Shape) (eval, error) {
	p, r, s, eff := v[0], v[1], v[2], v[3]
	if !(!math.IsInf(p, 0) && p >= 0) {
		return eval{}, outOfRange("p")
	}
	if err := needPos(r, "r"); err != nil {
		return eval{}, err
	}
	if err := needPos(s, "sigma_allow"); err != nil {
		return eval{}, err
	}
	if !(!math.IsInf(eff, 0) && eff > 0 && eff <= 1) {
		return eval{}, outOfRange("joint_efficiency")
	}
	c := 1.0
	if shape == ShapeSphere {
		c = 0.5
	}
	t := c * p * r / (eff * s)
	g := []float64{c * r / (eff * s), c * p / (eff * s), -t / s, -t / eff}
	return finiteEval(eval{v: []float64{t}, g: [][]float64{g}}, "p")
}

// fitPressure gives the contact pressure of a shrink fit and its gradient for
// [delta, r_i, r_c, r_o, E_inner, nu_inner, E_outer, nu_outer].
func fitPressure(v []float64) (float64, []float64, error) {
	delta, ri, rc, ro, ei, nui, eo, nuo := v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7]
	if !(!math.IsInf(delta, 0) && delta >= 0) {
		return 0, nil, outOfRange("delta")
	}
	for _, c := range []struct {
		x float64
		n string
	}{{ri, "r_i"}, {rc, "r_c"}, {ro, "r_o"}} {
		if err := needPos(c.x, c.n); err != nil {
			return 0, nil, err
		}
	}
	if !(ri < rc && rc < ro) {
		return 0, nil, outOfRange("r_c")
	}
	if err := needPos(ei, "E_inner"); err != nil {
		return 0, nil, err
	}
	if err := needPos(eo, "E_outer"); err != nil {
		return 0, nil, err
	}
	if err := needNu(nui); err != nil {
		return 0, nil, err
	}
	if err := needNu(nuo); err != nil {
		return 0, nil, err
	}
	do2 := (ro - rc) * (ro + rc)
	di2 := (rc - ri) * (rc + ri)
	fo := (ro*ro + rc*rc) / do2
	fi := (rc*rc + ri*ri) / di2
	gOut := (fo + nuo) / eo
	gIn := (fi - nui) / ei
	f := rc * (gOut + gIn)
	p := delta / f
	dfoRo := -4 * ro * rc * rc / (do2 * do2)
	dfoRc := 4 * rc * ro * ro / (do2 * do2)
	dfiRc := -4 * rc * ri * ri / (di2 * di2)
	dfiRi := 4 * ri * rc * rc / (di2 * di2)
	df := []float64{0, rc * dfiRi / ei, (gOut + gIn) + rc*(dfoRc/eo+dfiRc/ei), rc * dfoRo / eo,
		-rc * gIn / ei, -rc / ei, -rc * gOut / eo, rc / eo}
	g := make([]float64, 8)
	for i := range g {
		g[i] = -p * df[i] / f
	}
	g[0] = 1 / f
	ok := !math.IsNaN(p) && !math.IsInf(p, 0)
	for _, x := range g {
		ok = ok && !math.IsNaN(x) && !math.IsInf(x, 0)
	}
	if !ok {
		return 0, nil, notFinite("delta")
	}
	return p, g, nil
}

func evFit(v []float64) (eval, error) {
	p, g, err := fitPressure(v)
	if err != nil {
		return eval{}, err
	}
	return eval{v: []float64{p}, g: [][]float64{g}}, nil
}

func evMembrane(v []float64, shape Shape, ends EndCondition) (eval, error) {
	p, r, t := v[0], v[1], v[2]
	if err := needFin(p, "p"); err != nil {
		return eval{}, err
	}
	if err := needPos(r, "r"); err != nil {
		return eval{}, err
	}
	if err := needPos(t, "t"); err != nil {
		return eval{}, err
	}
	ch, ca := 0.5, 0.5
	if shape == ShapeCylinder {
		switch ends {
		case EndOpen:
			ch, ca = 1, 0
		case EndClosed:
			ch, ca = 1, 0.5
		default:
			return eval{}, outOfRange("ends")
		}
	}
	e := eval{v: make([]float64, 3), g: [][]float64{make([]float64, 3), make([]float64, 3), make([]float64, 3)}}
	for k, c := range []float64{ch, ca} {
		e.v[k] = c * p * r / t
		e.g[k] = []float64{c * r / t, c * p / t, -c * p * r / (t * t)}
	}
	e.v[2] = -p / 2
	e.g[2] = []float64{-0.5, 0, 0}
	return finiteEval(e, "p")
}

func evBore(v []float64, ends EndCondition) (eval, error) {
	pi, po, a, b, nu, sy := v[0], v[1], v[2], v[3], v[4], v[5]
	if err := needPos(sy, "Sy"); err != nil {
		return eval{}, err
	}
	sz, dsz, err := axial(ends, []float64{pi, po, a, b, nu})
	if err != nil {
		return eval{}, err
	}
	d := (b - a) * (b + a)
	st := (pi*(a*a+b*b) - 2*po*b*b) / d
	s := []float64{-pi, st, sz}
	g := [][]float64{make([]float64, 6), make([]float64, 6), make([]float64, 6)}
	g[0][0] = -1
	g[1][0] = (a*a + b*b) / d
	g[1][1] = -2 * b * b / d
	g[1][2] = (2*a*pi + 2*a*st) / d
	g[1][3] = (2*b*pi - 4*po*b - 2*b*st) / d
	copy(g[2][:5], dsz)
	ev := eval{v: make([]float64, 6), g: make([][]float64, 6), na: make([]string, 6)}
	for k := 0; k < 3; k++ {
		ev.v[k] = s[k]
		ev.g[k] = append([]float64(nil), g[k]...)
	}
	for k := 3; k < 6; k++ {
		ev.g[k] = make([]float64, 6)
	}
	d1, d2, d3 := s[0]-s[1], s[1]-s[2], s[2]-s[0]
	vm := math.Sqrt((d1*d1 + d2*d2 + d3*d3) / 2)
	ev.v[3] = vm
	imax, imin := 0, 0
	for k := 1; k < 3; k++ {
		if s[k] > s[imax] {
			imax = k
		}
		if s[k] < s[imin] {
			imin = k
		}
	}
	tmax, tmin := s[imax], s[imin]
	ev.v[4] = tmax - tmin
	nmax, nmin := 0, 0
	for _, x := range s {
		if x == tmax {
			nmax++
		}
		if x == tmin {
			nmin++
		}
	}
	if nmax > 1 || nmin > 1 {
		ev.na[4] = "the Tresca stress has a corner where two principal stresses are equal"
	} else {
		for i := 0; i < 6; i++ {
			ev.g[4][i] = g[imax][i] - g[imin][i]
		}
	}
	if vm == 0 {
		ev.na[3] = "the von Mises stress is 0 and its square root has no derivative"
		ev.na[5] = "the safety factor is infinite where the von Mises stress is 0"
		ev.v[5] = math.Inf(1)
	} else {
		for i := 0; i < 6; i++ {
			dq := d1*(g[0][i]-g[1][i]) + d2*(g[1][i]-g[2][i]) + d3*(g[2][i]-g[0][i])
			ev.g[3][i] = dq / (2 * vm)
		}
		ev.v[5] = sy / vm
		for i := 0; i < 6; i++ {
			ev.g[5][i] = -sy * ev.g[3][i] / (vm * vm)
		}
		ev.g[5][5] = 1 / vm
	}
	for _, x := range ev.v[:5] {
		if math.IsNaN(x) || math.IsInf(x, 0) {
			return eval{}, notFinite("p_i")
		}
	}
	for _, row := range ev.g {
		for _, x := range row {
			if math.IsNaN(x) || math.IsInf(x, 0) {
				return eval{}, notFinite("p_i")
			}
		}
	}
	return ev, nil
}

func evCompound(v []float64) (eval, error) {
	delta, pi, po, ri, rc, ro, ei, nui, eo, nuo, r := v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9], v[10]
	if err := needFin(pi, "p_i"); err != nil {
		return eval{}, err
	}
	if err := needFin(po, "p_o"); err != nil {
		return eval{}, err
	}
	if (pi != 0 || po != 0) && (ei != eo || nui != nuo) {
		// With two materials the pressure p_i also changes the contact pressure: not covered.
		return eval{}, outOfRange("E_outer")
	}
	whole, err := lamePair(2, []float64{pi, po, ri, ro, r})
	if err != nil {
		return eval{}, err
	}
	pc, gpc, err := fitPressure([]float64{delta, ri, rc, ro, ei, nui, eo, nuo})
	if err != nil {
		return eval{}, err
	}
	m := []int{0, 3, 4, 5, 6, 7, 8, 9}
	var fit eval
	var ia, ib, ipc int
	if r <= rc {
		fit, err = lamePair(2, []float64{0, pc, ri, rc, r})
		ia, ib, ipc = 3, 4, 1
	} else {
		fit, err = lamePair(2, []float64{pc, 0, rc, ro, r})
		ia, ib, ipc = 4, 5, 0
	}
	if err != nil {
		return eval{}, err
	}
	ev := eval{v: make([]float64, 2), g: [][]float64{make([]float64, 11), make([]float64, 11)}}
	for k := 0; k < 2; k++ {
		ev.v[k] = whole.v[k] + fit.v[k]
		for j, idx := range []int{1, 2, 3, 5, 10} {
			ev.g[k][idx] += whole.g[k][j]
		}
		ev.g[k][ia] += fit.g[k][2]
		ev.g[k][ib] += fit.g[k][3]
		ev.g[k][10] += fit.g[k][4]
		for j, idx := range m {
			ev.g[k][idx] += fit.g[k][ipc] * gpc[j]
		}
	}
	return finiteEval(ev, "r")
}

// Implemented lists the C names (without the rm_pressure_ prefix) of the functions of this port.
func Implemented() []string {
	return []string{
		"lame_radial_stress", "lame_hoop_stress", "thick_sphere_stresses",
		"thick_cylinder_axial_stress", "lame_radial_displacement", "thin_wall_required_thickness",
		"compound_cylinder_interface_pressure", "thin_wall_membrane_stresses",
		"thick_cylinder_bore_check", "compound_cylinder_stresses",
		"external_collapse_long", "external_collapse_finite", "external_collapse", "external_strain_factor",
		"largest_unsupported_length", "autofrettage_pressure", "full_yield_pressure",
		"autofrettage_residual_stresses", "thick_cylinder_thermal_stress",
		"pipe_pressure_thickness", "pipe_pressure_thickness_simple", "pipe_pressure_from_thickness",
		"pipe_thickness_with_allowances", "pipe_order_thickness", "pipe_bending_stress",
		"pipe_torsion_stress", "pipe_displacement_stress", "pipe_sustained_stress",
		"pipe_sustained_check", "saddle_bending_moments", "saddle_longitudinal_stress",
		"saddle_shear_stress",
		"cylinder_thickness_hoop", "cylinder_pressure_hoop", "cylinder_thickness_axial", "cylinder_pressure_axial", "sphere_thickness", "sphere_pressure", "ellipsoidal_head_stresses", "ellipsoidal_head_thickness", "ellipsoidal_head_pressure", "conical_shell_stresses", "conical_shell_thickness", "conical_shell_pressure", "flat_circular_cover_thickness", "flat_circular_cover_pressure", "opening_area_balance", "flange_bolt_loads",
	}
}
