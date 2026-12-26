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

// Implemented lists the C names (without the rm_pressure_ prefix) of the functions of this port.
func Implemented() []string {
	return []string{"lame_radial_stress", "lame_hoop_stress", "thick_sphere_stresses"}
}
