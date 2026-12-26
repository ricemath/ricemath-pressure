package pressure

import "math"

// Criterion tells which yield criterion the autofrettage and full-yield functions use.
type Criterion int

// The yield criteria.
const (
	Tresca Criterion = iota
	VonMisesClosedEnds
)

const trescaK = 1.0 / 2.0

func kOf(c Criterion) float64 {
	if c == Tresca {
		return trescaK
	}
	return 1 / math.Sqrt(3)
}

func kd(n int, c Criterion) dual { return dconst(n, kOf(c)) }

func (a dual) add(b dual) dual {
	d := make([]float64, len(a.d))
	for i := range d {
		d[i] = a.d[i] + b.d[i]
	}
	return dual{a.v + b.v, d}
}

func (a dual) ln() dual { return a.chain(math.Log(a.v), 1/a.v) }

// LengthLimit is the result of LargestUnsupportedLength: AnyLength is true when the long-tube
// pressure already carries the load, else Length is the largest unsupported length in m.
type LengthLimit struct {
	AnyLength bool
	Length    float64
}

// LargestUnsupportedLength gives the largest length in m between supports for which the finite-length
// collapse pressure is at least p times designFactor. p, e in Pa; nu; t, d in m.
func LargestUnsupportedLength(p, e, nu, t, d, designFactor float64) (LengthLimit, error) {
	if err := needPos(p, "p"); err != nil {
		return LengthLimit{}, err
	}
	if err := needPos(designFactor, "design_factor"); err != nil {
		return LengthLimit{}, err
	}
	a, err := ExternalCollapseLong(e, nu, t, d)
	if err != nil {
		return LengthLimit{}, err
	}
	q := p * designFactor
	if a >= q {
		return LengthLimit{AnyLength: true}, nil
	}
	x := dconst(0, t/d)
	coef := finiteCoefficient(dconst(0, e), dconst(0, nu), x).v
	length := d * (coef/q + collapseOffset*math.Sqrt(t/d))
	if math.IsNaN(length) || math.IsInf(length, 0) {
		return LengthLimit{}, notFinite("p")
	}
	return LengthLimit{Length: length}, nil
}

func checkRadii(ri, ro, c float64) error {
	if err := needPos(ri, "r_i"); err != nil {
		return err
	}
	if err := needPos(ro, "r_o"); err != nil {
		return err
	}
	if ri >= ro {
		return outOfRange("r_o")
	}
	if math.IsNaN(c) || math.IsInf(c, 0) || c < ri || c > ro {
		return outOfRange("c")
	}
	return nil
}

func evAutofrettage(v []float64, crit Criterion) (eval, error) {
	ri, ro, c, sy := v[0], v[1], v[2], v[3]
	if err := checkRadii(ri, ro, c); err != nil {
		return eval{}, err
	}
	if err := needPos(sy, "sy"); err != nil {
		return eval{}, err
	}
	dri, dro, dc, dsy := dvar(4, ri, 0), dvar(4, ro, 1), dvar(4, c, 2), dvar(4, sy, 3)
	one, two := dconst(4, 1), dconst(4, 2)
	p := kd(4, crit).mul(dsy).mul(one.sub(dc.mul(dc).div(dro.mul(dro))).add(two.mul(dc.div(dri).ln())))
	return ev1(p, "c")
}

func evFull(v []float64, crit Criterion) (eval, error) {
	ri, ro, sy := v[0], v[1], v[2]
	if err := needPos(ri, "r_i"); err != nil {
		return eval{}, err
	}
	if err := needPos(ro, "r_o"); err != nil {
		return eval{}, err
	}
	if err := needPos(sy, "sy"); err != nil {
		return eval{}, err
	}
	if ri >= ro {
		return eval{}, outOfRange("r_o")
	}
	p := dconst(3, 2).mul(kd(3, crit)).mul(dvar(3, sy, 2)).mul(dvar(3, ro, 1).div(dvar(3, ri, 0)).ln())
	return ev1(p, "r_o")
}

// AutofrettageResidual is the residual stress pair in Pa, and whether the bore yields again on unloading.
type AutofrettageResidual struct {
	Radial, Hoop float64
	BoreReyields bool
}

func residualDual(v []dual, crit Criterion) [2]dual {
	ri, ro, c, sy, r := v[0], v[1], v[2], v[3], v[4]
	one, two := dconst(5, 1), dconst(5, 2)
	y := two.mul(kd(5, crit)).mul(sy)
	pp := one.sub(c.mul(c).div(ro.mul(ro))).div(two).add(c.div(ri).ln())
	p := y.mul(pp)
	var sr, st dual
	if r.v <= c.v {
		sr = y.mul(r.div(ri).ln().sub(pp))
		st = sr.add(y)
	} else {
		h := y.div(two)
		sr = h.mul(c.mul(c).div(ro.mul(ro)).sub(c.mul(c).div(r.mul(r))))
		st = h.mul(c.mul(c).div(ro.mul(ro)).add(c.mul(c).div(r.mul(r))))
	}
	f := p.mul(ri).mul(ri).div(ro.mul(ro).sub(ri.mul(ri)))
	ur := f.mul(one.sub(ro.mul(ro).div(r.mul(r))))
	ut := f.mul(one.add(ro.mul(ro).div(r.mul(r))))
	return [2]dual{sr.sub(ur), st.sub(ut)}
}

func evResidual(v []float64, crit Criterion) (eval, error) {
	ri, ro, c, sy, r := v[0], v[1], v[2], v[3], v[4]
	if err := checkRadii(ri, ro, c); err != nil {
		return eval{}, err
	}
	if err := needPos(sy, "sy"); err != nil {
		return eval{}, err
	}
	if math.IsNaN(r) || math.IsInf(r, 0) || r < ri || r > ro {
		return eval{}, outOfRange("r")
	}
	d := []dual{dvar(5, ri, 0), dvar(5, ro, 1), dvar(5, c, 2), dvar(5, sy, 3), dvar(5, r, 4)}
	o := residualDual(d, crit)
	return finiteEval(eval{v: []float64{o[0].v, o[1].v}, g: [][]float64{o[0].d, o[1].d}}, "r")
}

// AutofrettageResidualStresses gives the residual radial and hoop stress in Pa at radius r after
// autofrettage to the elastic-plastic radius c. Radii in m, sy in Pa.
func AutofrettageResidualStresses(rI, rO, c, sy float64, criterion Criterion, r float64) (AutofrettageResidual, error) {
	e, err := evResidual([]float64{rI, rO, c, sy, r}, criterion)
	if err != nil {
		return AutofrettageResidual{}, err
	}
	p, err := AutofrettagePressure(rI, rO, c, sy, criterion)
	if err != nil {
		return AutofrettageResidual{}, err
	}
	limit := 2 * kOf(criterion) * sy * (1 - rI*rI/(rO*rO))
	return AutofrettageResidual{Radial: e.v[0], Hoop: e.v[1], BoreReyields: p > limit}, nil
}

// AutofrettageResidualStressesU is AutofrettageResidualStresses with measured inputs.
func AutofrettageResidualStressesU(rI, rO, c, sy Measured, criterion Criterion, r Measured) (RadialHoopU, error) {
	values, sd := measuredParts([]Measured{rI, rO, c, sy, r})
	res, err := AutofrettageResidualStressesPropagate(values, sd, nil, criterion)
	if err != nil {
		return RadialHoopU{}, err
	}
	return RadialHoopU{Radial: res.Outputs[0], Hoop: res.Outputs[1]}, nil
}

func evThermal(v []float64) (eval, error) {
	e, alpha, nu, ri, ro, dt, r := v[0], v[1], v[2], v[3], v[4], v[5], v[6]
	if err := needPos(e, "e"); err != nil {
		return eval{}, err
	}
	if err := needPos(alpha, "alpha"); err != nil {
		return eval{}, err
	}
	if err := needNu(nu); err != nil {
		return eval{}, err
	}
	if err := needPos(ri, "r_i"); err != nil {
		return eval{}, err
	}
	if err := needPos(ro, "r_o"); err != nil {
		return eval{}, err
	}
	if ri >= ro {
		return eval{}, outOfRange("r_o")
	}
	if err := needFin(dt, "dt"); err != nil {
		return eval{}, err
	}
	if math.IsNaN(r) || math.IsInf(r, 0) || r < ri || r > ro {
		return eval{}, outOfRange("r")
	}
	one, two := dconst(7, 1), dconst(7, 2)
	de, da, dn, dri, dro, ddt, dr := dvar(7, e, 0), dvar(7, alpha, 1), dvar(7, nu, 2), dvar(7, ri, 3), dvar(7, ro, 4), dvar(7, dt, 5), dvar(7, r, 6)
	bigL := dro.div(dri).ln()
	k := de.mul(da).mul(ddt).div(two.mul(one.sub(dn)).mul(bigL))
	m := dri.mul(dri).div(dro.mul(dro).sub(dri.mul(dri)))
	lr := dro.div(dr).ln()
	zero := dconst(7, 0)
	o0 := k.mul(zero.sub(lr).sub(m.mul(one.sub(dro.mul(dro).div(dr.mul(dr)))).mul(bigL)))
	o1 := k.mul(one.sub(lr).sub(m.mul(one.add(dro.mul(dro).div(dr.mul(dr)))).mul(bigL)))
	o2 := k.mul(one.sub(two.mul(lr)).sub(two.mul(m).mul(bigL)))
	return finiteEval(eval{v: []float64{o0.v, o1.v, o2.v}, g: [][]float64{o0.d, o1.d, o2.d}}, "r")
}
