package pressure

import "math"

const (
	collapseCoefficient = 242.0 / 100.0 // the printed coefficient of formula [9]
	collapseOffset      = 45.0 / 100.0  // the printed offset of formula [9]
)

// CollapseMode tells which formula gives the external collapse pressure.
type CollapseMode int

// The collapse modes.
const (
	LongTube CollapseMode = iota
	FiniteLength
)

// ExternalCollapseResult is the collapse pressure in Pa and the formula that governs.
type ExternalCollapseResult struct {
	Pressure  float64
	Governing CollapseMode
}

func ev1(x dual, arg string) (eval, error) {
	return finiteEval(eval{v: []float64{x.v}, g: [][]float64{x.d}}, arg)
}

func longDual(e, nu, x dual) dual {
	one := dconst(len(e.d), 1)
	two := dconst(len(e.d), 2)
	return two.mul(e).div(one.sub(nu.mul(nu))).mul(x).mul(x).mul(x)
}

func finiteCoefficient(e, nu, x dual) dual {
	s := dconst(len(e.d), 1).sub(nu.mul(nu))
	return dconst(len(e.d), collapseCoefficient).mul(e).mul(x).mul(x).mul(x.sqrt()).div(s.sqrt().mul(s.sqrt().sqrt()))
}

func finiteDual(e, nu, x, lOverD dual) (dual, error) {
	den := lOverD.sub(dconst(len(e.d), collapseOffset).mul(x.sqrt()))
	if den.v <= 0 {
		return dual{}, outOfRange("length")
	}
	return finiteCoefficient(e, nu, x).div(den), nil
}

func checkShell(e, nu, t, d float64) error {
	if err := needPos(e, "e"); err != nil {
		return err
	}
	if err := needNu(nu); err != nil {
		return err
	}
	if err := needPos(t, "t"); err != nil {
		return err
	}
	if err := needPos(d, "d"); err != nil {
		return err
	}
	if t >= d {
		return outOfRange("t")
	}
	return nil
}

func evLong(v []float64) (eval, error) {
	e, nu, t, d := v[0], v[1], v[2], v[3]
	if err := checkShell(e, nu, t, d); err != nil {
		return eval{}, err
	}
	x := dvar(4, t, 2).div(dvar(4, d, 3))
	return ev1(longDual(dvar(4, e, 0), dvar(4, nu, 1), x), "t")
}

func evFinite(v []float64) (eval, error) {
	e, nu, t, d, l := v[0], v[1], v[2], v[3], v[4]
	if err := checkShell(e, nu, t, d); err != nil {
		return eval{}, err
	}
	if err := needPos(l, "length"); err != nil {
		return eval{}, err
	}
	x := dvar(5, t, 2).div(dvar(5, d, 3))
	r, err := finiteDual(dvar(5, e, 0), dvar(5, nu, 1), x, dvar(5, l, 4).div(dvar(5, d, 3)))
	if err != nil {
		return eval{}, err
	}
	return ev1(r, "length")
}

// ExternalCollapse is the external collapse pressure in Pa of a tube: the larger of the long-tube
// and finite-length values, with the formula that governs. e in Pa, nu, t and d in m, length in m.
func ExternalCollapse(e, nu, t, d, length float64) (ExternalCollapseResult, error) {
	a, err := ExternalCollapseLong(e, nu, t, d)
	if err != nil {
		return ExternalCollapseResult{}, err
	}
	if err := needPos(length, "length"); err != nil {
		return ExternalCollapseResult{}, err
	}
	b, err := ExternalCollapseFinite(e, nu, t, d, length)
	var pe *Error
	switch {
	case err == nil && b > a:
		return ExternalCollapseResult{b, FiniteLength}, nil
	case err == nil, asOutOfRange(err, &pe) && pe.Name == "length":
		return ExternalCollapseResult{a, LongTube}, nil
	}
	return ExternalCollapseResult{}, err
}

func asOutOfRange(err error, pe **Error) bool {
	e, ok := err.(*Error)
	*pe = e
	return ok && e.Kind == KindOutOfRange
}

// evStrain gives the strain factor; mode < 0 picks the larger collapse pressure.
func evStrain(v []float64, mode int) (eval, error) {
	nu, d, t, l := v[0], v[1], v[2], v[3]
	if err := checkShell(1, nu, t, d); err != nil {
		return eval{}, err
	}
	if err := needPos(l, "length"); err != nil {
		return eval{}, err
	}
	x := dvar(4, t, 2).div(dvar(4, d, 1))
	one := dconst(4, 1)
	n := dvar(4, nu, 0)
	a := longDual(one, n, x)
	b, berr := finiteDual(one, n, x, dvar(4, l, 3).div(dvar(4, d, 1)))
	p := a
	if berr == nil && (mode == int(FiniteLength) || (mode < 0 && b.v > a.v)) {
		p = b
	}
	return ev1(p.mul(dvar(4, d, 1)).div(dconst(4, 2).mul(dvar(4, t, 2))), "length")
}

// ExternalStrainFactorPropagate is the Propagate form of ExternalStrainFactor: inputs nu, d, t, length.
// Near the seam of the two formulas it gives the larger standard deviation and a warning.
func ExternalStrainFactorPropagate(values, stdDevs []float64, correlation [][]float64) (Propagated, error) {
	names := []string{"nu", "d", "t", "length"}
	ranges := []rng{rNu, rPos, rPos, rPos}
	run := func(m int) (Propagated, error) {
		s, err := propagateSet(names, ranges, func(v []float64) (eval, error) { return evStrain(v, m) }, values, stdDevs, correlation)
		if err != nil {
			return Propagated{}, err
		}
		return s.first()
	}
	main, err := run(-1)
	if err != nil {
		return Propagated{}, err
	}
	long, e1 := run(int(LongTube))
	fin, e2 := run(int(FiniteLength))
	if e1 != nil || e2 != nil {
		return main, nil
	}
	gap := math.Abs(long.Output.Value - fin.Output.Value)
	reach := 2 * math.Max(long.Output.StdDev, fin.Output.StdDev)
	if gap <= reach {
		pick := long
		if fin.Output.StdDev > long.Output.StdDev {
			pick = fin
		}
		pick.Output.Value = main.Output.Value
		if pick.Output.Warning == "" {
			pick.Output.Warning = "near_limit:length"
		}
		return pick, nil
	}
	return main, nil
}
