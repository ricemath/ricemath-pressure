package pressure

import "math"

const zeroRoot = "the derivative of a square root or an absolute value at 0 is not finite"

func needNonneg(x float64, arg string) error {
	if math.IsNaN(x) || math.IsInf(x, 0) || x < 0 {
		return outOfRange(arg)
	}
	return nil
}

// first gives the first error of a list of checks.
func firstErr(errs ...error) error {
	for _, e := range errs {
		if e != nil {
			return e
		}
	}
	return nil
}

// one makes the eval of a function with one output and a hand-written gradient.
func one(val float64, g []float64, arg, na string) (eval, error) {
	e := eval{v: []float64{val}, g: [][]float64{g}}
	if na != "" {
		e.na = []string{na}
	}
	return finiteEval(e, arg)
}

func checkPDS(v []float64, first string) error {
	return firstErr(needNonneg(v[0], first), needPos(v[1], "d_o"), needPos(v[2], "s"))
}

func evPipeThickness(v []float64) (eval, error) {
	if err := checkPDS(v, "p"); err != nil {
		return eval{}, err
	}
	p, d, s := v[0], v[1], v[2]
	if p >= s {
		return eval{}, outOfRange("p")
	}
	r := math.Sqrt((s - p) / (s + p))
	q := (s + p) * (s + p) * r
	// 1 - r = 2 p / ((s + p) (1 + r)) keeps the digits for a small p / s.
	return one(d*p/((s+p)*(1+r)), []float64{d * s / (2 * q), (1 - r) / 2, -d * p / (2 * q)}, "p", "")
}

func evPipeSimple(v []float64) (eval, error) {
	if err := checkPDS(v, "p"); err != nil {
		return eval{}, err
	}
	p, d, s := v[0], v[1], v[2]
	return one(p*d/(2*s), []float64{d / (2 * s), p / (2 * s), -p * d / (2 * s * s)}, "p", "")
}

func evPipePressure(v []float64) (eval, error) {
	if err := checkPDS(v, "t"); err != nil {
		return eval{}, err
	}
	t, d, s := v[0], v[1], v[2]
	if 2*t >= d {
		return eval{}, outOfRange("t")
	}
	u := 2 * t / d
	x := 1 - u
	y := x * x
	w := (1 + y) * (1 + y)
	du := 4 * s * x / w
	return one(s*u*(2-u)/(1+y), []float64{du * 2 / d, -du * 2 * t / (d * d), (1 - y) / (1 + y)}, "t", "")
}

func evPipeAllow(v []float64) (eval, error) {
	if err := firstErr(needNonneg(v[0], "t"), needNonneg(v[1], "c")); err != nil {
		return eval{}, err
	}
	return one(v[0]+v[1], []float64{1, 1}, "t", "")
}

func evPipeOrder(v []float64) (eval, error) {
	if err := needNonneg(v[0], "t_m"); err != nil {
		return eval{}, err
	}
	if math.IsNaN(v[1]) || v[1] < 0 || v[1] >= 1 {
		return eval{}, outOfRange("tol")
	}
	k := 1 - v[1]
	return one(v[0]/k, []float64{1 / k, v[0] / (k * k)}, "t_m", "")
}

// bendParts gives the combined bending stress, its derivatives for [m_in, m_out, i_in, i_out, z]
// and whether the root is at 0.
func bendParts(mIn, mOut, iIn, iOut, z float64) (float64, [5]float64, bool) {
	a := iIn * mIn
	b := iOut * mOut
	rad := math.Sqrt(a*a + b*b)
	if rad == 0 {
		return 0, [5]float64{}, true
	}
	s := rad / z
	return s, [5]float64{a * iIn / (rad * z), b * iOut / (rad * z), a * mIn / (rad * z), b * mOut / (rad * z), -s / z}, false
}

func checkBend(v []float64) error {
	return firstErr(needFin(v[0], "m_in"), needFin(v[1], "m_out"), needNonneg(v[2], "i_in"), needNonneg(v[3], "i_out"), needPos(v[4], "z"))
}

func evPipeBend(v []float64) (eval, error) {
	if err := checkBend(v); err != nil {
		return eval{}, err
	}
	s, g, zero := bendParts(v[0], v[1], v[2], v[3], v[4])
	na := ""
	if zero {
		na = zeroRoot
	}
	return one(s, g[:], "m_in", na)
}

func evPipeTorsion(v []float64) (eval, error) {
	if err := firstErr(needFin(v[0], "m_t"), needPos(v[1], "z")); err != nil {
		return eval{}, err
	}
	return one(v[0]/(2*v[1]), []float64{1 / (2 * v[1]), -v[0] / (2 * v[1] * v[1])}, "m_t", "")
}

// combParts gives sqrt((|s_a| + s_b)^2 + 4 s_t^2), its derivatives and whether it has no derivative.
func combParts(sA, sB, sT float64) (float64, [3]float64, bool) {
	u := math.Abs(sA) + sB
	rad := math.Sqrt(u*u + 4*sT*sT)
	if rad == 0 {
		return 0, [3]float64{}, true
	}
	sign := 1.0
	if sA < 0 {
		sign = -1
	}
	return rad, [3]float64{sign * u / rad, u / rad, 4 * sT / rad}, sA == 0
}

func evPipeDisp(v []float64) (eval, error) {
	if err := firstErr(needFin(v[0], "s_a"), needNonneg(v[1], "s_b"), needFin(v[2], "s_t")); err != nil {
		return eval{}, err
	}
	s, g, na := combParts(v[0], v[1], v[2])
	reason := ""
	if na {
		reason = zeroRoot
	}
	return one(s, g[:], "s_a", reason)
}

func evPipeSustained(v []float64) (eval, error) {
	p, d, t, fa, mi, mo, mt, ii, io, area, z := v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9], v[10]
	if err := firstErr(needNonneg(p, "p"), needPos(d, "d"), needPos(t, "t"), needFin(fa, "f_axial"),
		checkBend([]float64{mi, mo, ii, io, z}), needFin(mt, "m_t"), needPos(area, "area")); err != nil {
		return eval{}, err
	}
	if 2*t >= d {
		return eval{}, outOfRange("t")
	}
	di := d - 2*t
	sa := (fa + p*math.Pi*di*di/4) / area
	sb, gb, zb := bendParts(mi, mo, ii, io, z)
	st := mt / (2 * z)
	s, gc, nc := combParts(sa, sb, st)
	dsa := [4]float64{math.Pi * di * di / (4 * area), p * math.Pi * di / (2 * area), -p * math.Pi * di / area, 1 / area}
	g := make([]float64, 11)
	g[0] = gc[0] * dsa[0]
	g[1] = gc[0] * dsa[1]
	g[2] = gc[0] * dsa[2]
	g[3] = gc[0] * dsa[3]
	g[4] = gc[1] * gb[0]
	g[5] = gc[1] * gb[1]
	g[6] = gc[2] / (2 * z)
	g[7] = gc[1] * gb[2]
	g[8] = gc[1] * gb[3]
	g[9] = -gc[0] * sa / area
	g[10] = gc[1]*gb[4] - gc[2]*st/z
	na := ""
	if nc || zb {
		na = zeroRoot
	}
	return one(s, g, "p", na)
}

func evPipeCheck(v []float64) (eval, error) {
	if err := firstErr(needNonneg(v[0], "s_l"), needPos(v[1], "s_h")); err != nil {
		return eval{}, err
	}
	e := eval{
		v: []float64{v[0] / v[1], v[1] - v[0]},
		g: [][]float64{{1 / v[1], -v[0] / (v[1] * v[1])}, {-1, 1}},
	}
	return finiteEval(e, "s_l")
}

func evSaddleMoments(v []float64) (eval, error) {
	q, l, r, h, a := v[0], v[1], v[2], v[3], v[4]
	if err := firstErr(needNonneg(q, "q"), needPos(l, "l"), needNonneg(r, "r"), needNonneg(h, "h"), needNonneg(a, "a")); err != nil {
		return eval{}, err
	}
	if 2*a > l {
		return eval{}, outOfRange("a")
	}
	w := r*r - h*h
	dd := 1 + 4*h/(3*l)
	dl := -4 * h / (3 * l * l)
	dh := 4 / (3 * l)
	n2 := l + 2*w/l
	g := a - a*a/l + w/(2*l)
	dd2 := dd * dd
	e := eval{
		v: []float64{q*n2/(4*dd) - q*a, q * (g/dd - a)},
		g: [][]float64{
			{
				n2/(4*dd) - a,
				q * ((1-2*w/(l*l))/(4*dd) - n2*dl/(4*dd2)),
				q * (4 * r / l) / (4 * dd),
				q * ((-4*h/l)/(4*dd) - n2*dh/(4*dd2)),
				-q,
			},
			{
				g/dd - a,
				q * ((a*a/(l*l)-w/(2*l*l))/dd - g*dl/dd2),
				q * r / (l * dd),
				q * (-h/(l*dd) - g*dh/dd2),
				q * ((1-2*a/l)/dd - 1),
			},
		},
	}
	return finiteEval(e, "q")
}

func evSaddleLong(v []float64) (eval, error) {
	if err := firstErr(needFin(v[0], "m"), needPos(v[1], "r"), needPos(v[2], "t"), needPos(v[3], "k1")); err != nil {
		return eval{}, err
	}
	m, r, t, k := v[0], v[1], v[2], v[3]
	s := m / (k * math.Pi * r * r * t)
	return one(s, []float64{1 / (k * math.Pi * r * r * t), -2 * s / r, -s / t, -s / k}, "m", "")
}

func evSaddleShear(v []float64) (eval, error) {
	if err := firstErr(needFin(v[0], "v"), needPos(v[1], "r"), needPos(v[2], "t")); err != nil {
		return eval{}, err
	}
	f, r, t := v[0], v[1], v[2]
	s := f / (math.Pi * r * t)
	return one(s, []float64{1 / (math.Pi * r * t), -s / r, -s / t}, "v", "")
}
