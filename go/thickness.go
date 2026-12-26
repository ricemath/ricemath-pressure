package pressure

import "math"

// CoverEdge is the edge of a flat circular cover.
type CoverEdge int

// The edges: clamped (largest stress 3 P a^2 / (4 t^2) at the edge) and free turning (simply
// supported; largest stress 3 (3 + nu) P a^2 / (8 t^2) at the centre).
const (
	CoverClamped CoverEdge = iota
	CoverFreeTurning
)

const (
	coverClampedK = 3.0 / 4.0 // exact ratio 3/4
	coverFreeK    = 3.0 / 8.0 // exact ratio 3/8
	tieTol        = 1e-12     // relative tolerance for equal candidates
)

var (
	rAngle = rng{0, math.Pi / 2}
	rNn    = rPos
)

func needNonneg(x float64, arg string) error {
	if math.IsNaN(x) || math.IsInf(x, 0) || x < 0 {
		return outOfRange(arg)
	}
	return nil
}

func needEff(e float64) error {
	if math.IsNaN(e) || e <= 0 || e > 1 {
		return outOfRange("e")
	}
	return nil
}

func needAngle(a float64) error {
	if math.IsNaN(a) || a < 0 || a >= math.Pi/2 {
		return outOfRange("alpha")
	}
	return nil
}

// newEval gives an empty result with m outputs of n inputs each.
func newEval(n, m int) eval {
	e := eval{v: make([]float64, m), g: make([][]float64, m), na: make([]string, m)}
	for i := range e.g {
		e.g[i] = make([]float64, n)
	}
	return e
}

func forward(v []float64, f, dfdp, dfdw float64) (eval, error) {
	r, s, e := v[1], v[2], v[3]
	o := newEval(4, 1)
	o.v[0] = r * f
	o.g[0] = []float64{r * dfdp, f, r * dfdw * e, r * dfdw * s}
	return finiteEval(o, "p")
}

func inverse(v []float64, f, dfdx float64) (eval, error) {
	t, r, s, e := v[0], v[1], v[2], v[3]
	w := s * e
	x := t / r
	o := newEval(4, 1)
	o.v[0] = w * f
	o.g[0] = []float64{w * dfdx / r, -x * w * dfdx / r, e * f, s * f}
	return finiteEval(o, "t")
}

func checkPRW(v []float64, pname string) (float64, error) {
	if err := needNonneg(v[0], pname); err != nil {
		return 0, err
	}
	if err := needPos(v[1], "r"); err != nil {
		return 0, err
	}
	if err := needPos(v[2], "s"); err != nil {
		return 0, err
	}
	if err := needEff(v[3]); err != nil {
		return 0, err
	}
	return v[2] * v[3], nil
}

func evCylHoopT(v []float64) (eval, error) {
	w, err := checkPRW(v, "p")
	if err != nil {
		return eval{}, err
	}
	p := v[0]
	if p >= w {
		return eval{}, outOfRange("p")
	}
	sq := math.Sqrt((w + p) / (w - p))
	f := 2 * p / ((w - p) * (sq + 1))
	den := sq * (w - p) * (w - p)
	return forward(v, f, w/den, -p/den)
}

func evCylHoopP(v []float64) (eval, error) {
	if _, err := checkPRW(v, "t"); err != nil {
		return eval{}, err
	}
	x := v[0] / v[1]
	y := x * (x + 2)
	return inverse(v, y/(y+2), 2*(2*x+2)/((y+2)*(y+2)))
}

func evCylAxialT(v []float64) (eval, error) {
	w, err := checkPRW(v, "p")
	if err != nil {
		return eval{}, err
	}
	p := v[0]
	sq := math.Sqrt(1 + p/w)
	f := (p / w) / (sq + 1)
	return forward(v, f, 1/(2*sq*w), -p/(2*sq*w*w))
}

func evCylAxialP(v []float64) (eval, error) {
	if _, err := checkPRW(v, "t"); err != nil {
		return eval{}, err
	}
	x := v[0] / v[1]
	return inverse(v, x*(x+2), 2*x+2)
}

func evSphereT(v []float64) (eval, error) {
	w, err := checkPRW(v, "p")
	if err != nil {
		return eval{}, err
	}
	p := v[0]
	if p >= 2*w {
		return eval{}, outOfRange("p")
	}
	q := 2*w - p
	k := math.Cbrt(2 * (w + p) / q)
	f := 3 * p / (q * (k*k + k + 1))
	dfdc := 1 / (3 * k * k)
	return forward(v, f, dfdc*6*w/(q*q), -dfdc*6*p/(q*q))
}

func evSphereP(v []float64) (eval, error) {
	if _, err := checkPRW(v, "t"); err != nil {
		return eval{}, err
	}
	x := v[0] / v[1]
	n := x * (x*x + 3*x + 3)
	d := (n + 3) * (n + 3)
	return inverse(v, 2*n/(n+3), 6/d*3*(1+x)*(1+x))
}

// ellMax gives the largest stress per unit of p a/b head shape, its derivatives in a and b, and
// whether two candidates are equal.
func ellMax(a, b float64) (m, ma, mb float64, tie bool) {
	g := a - a*a*a/(2*b*b)
	sg := 1.0
	if g < 0 {
		sg = -1
	}
	cand := [3][3]float64{
		{a * a / (2 * b), a / b, -a * a / (2 * b * b)},
		{a / 2, 0.5, 0},
		{sg * g, sg * (1 - 3*a*a/(2*b*b)), sg * a * a * a / (b * b * b)},
	}
	best := 0
	for i := 1; i < 3; i++ {
		if cand[i][0] > cand[best][0] {
			best = i
		}
	}
	for i := 0; i < 3; i++ {
		if i != best && math.Abs(cand[best][0]-cand[i][0]) <= tieTol*cand[best][0] {
			tie = true
		}
	}
	return cand[best][0], cand[best][1], cand[best][2], tie
}

func checkHead(p, a, b float64) error {
	if err := needNonneg(p, "p"); err != nil {
		return err
	}
	if err := needPos(a, "a"); err != nil {
		return err
	}
	return needPos(b, "b")
}

func evEllStress(v []float64) (eval, error) {
	p, a, b, t := v[0], v[1], v[2], v[3]
	if err := checkHead(p, a, b); err != nil {
		return eval{}, err
	}
	if err := needPos(t, "t"); err != nil {
		return eval{}, err
	}
	k := 1 - a*a/(2*b*b)
	o := newEval(4, 3)
	crown := p * a * a / (2 * b * t)
	mer := p * a / (2 * t)
	hoop := p * a * k / t
	o.v = []float64{crown, mer, hoop}
	o.g[0] = []float64{a * a / (2 * b * t), p * a / (b * t), -crown / b, -crown / t}
	o.g[1] = []float64{a / (2 * t), p / (2 * t), 0, -mer / t}
	o.g[2] = []float64{a * k / t, p / t * (1 - 3*a*a/(2*b*b)), p * a * a * a / (b * b * b * t), -hoop / t}
	return finiteEval(o, "p")
}

const ellTieReason = "the largest stress changes its place near this head shape"

func evEllT(v []float64) (eval, error) {
	p, a, b, s, e := v[0], v[1], v[2], v[3], v[4]
	if err := checkHead(p, a, b); err != nil {
		return eval{}, err
	}
	if err := needPos(s, "s"); err != nil {
		return eval{}, err
	}
	if err := needEff(e); err != nil {
		return eval{}, err
	}
	w := s * e
	m, ma, mb, tie := ellMax(a, b)
	t := p * m / w
	o := newEval(5, 1)
	o.v[0] = t
	o.g[0] = []float64{m / w, p * ma / w, p * mb / w, -t / s, -t / e}
	if tie {
		o.na[0] = ellTieReason
	}
	return finiteEval(o, "p")
}

func evEllP(v []float64) (eval, error) {
	t, a, b, s, e := v[0], v[1], v[2], v[3], v[4]
	if err := needNonneg(t, "t"); err != nil {
		return eval{}, err
	}
	if err := checkHead(0, a, b); err != nil {
		return eval{}, err
	}
	if err := needPos(s, "s"); err != nil {
		return eval{}, err
	}
	if err := needEff(e); err != nil {
		return eval{}, err
	}
	w := s * e
	m, ma, mb, tie := ellMax(a, b)
	p := w * t / m
	o := newEval(5, 1)
	o.v[0] = p
	o.g[0] = []float64{w / m, -p * ma / m, -p * mb / m, p / s, p / e}
	if tie {
		o.na[0] = ellTieReason
	}
	return finiteEval(o, "t")
}

func evConeStress(v []float64) (eval, error) {
	p, r, t, al := v[0], v[1], v[2], v[3]
	if err := needNonneg(p, "p"); err != nil {
		return eval{}, err
	}
	if err := needPos(r, "r"); err != nil {
		return eval{}, err
	}
	if err := needPos(t, "t"); err != nil {
		return eval{}, err
	}
	if err := needAngle(al); err != nil {
		return eval{}, err
	}
	c := math.Cos(al)
	h := p * r / (t * c)
	tn := math.Tan(al)
	o := newEval(4, 2)
	o.v = []float64{h, h / 2}
	o.g[0] = []float64{r / (t * c), p / (t * c), -h / t, h * tn}
	o.g[1] = []float64{r / (2 * t * c), p / (2 * t * c), -h / (2 * t), h * tn / 2}
	return finiteEval(o, "alpha")
}

func checkConeRSE(r, s, e, al float64) error {
	if err := needPos(r, "r"); err != nil {
		return err
	}
	if err := needPos(s, "s"); err != nil {
		return err
	}
	if err := needEff(e); err != nil {
		return err
	}
	return needAngle(al)
}

func evConeT(v []float64) (eval, error) {
	p, r, s, e, al := v[0], v[1], v[2], v[3], v[4]
	if err := needNonneg(p, "p"); err != nil {
		return eval{}, err
	}
	if err := checkConeRSE(r, s, e, al); err != nil {
		return eval{}, err
	}
	c := math.Cos(al)
	w := s * e
	t := p * r / (w * c)
	o := newEval(5, 1)
	o.v[0] = t
	o.g[0] = []float64{r / (w * c), p / (w * c), -t / s, -t / e, t * math.Tan(al)}
	return finiteEval(o, "p")
}

func evConeP(v []float64) (eval, error) {
	t, r, s, e, al := v[0], v[1], v[2], v[3], v[4]
	if err := needNonneg(t, "t"); err != nil {
		return eval{}, err
	}
	if err := checkConeRSE(r, s, e, al); err != nil {
		return eval{}, err
	}
	c := math.Cos(al)
	w := s * e
	p := w * t * c / r
	o := newEval(5, 1)
	o.v[0] = p
	o.g[0] = []float64{w * c / r, -p / r, p / s, p / e, -w * t * math.Sin(al) / r}
	return finiteEval(o, "t")
}

func coverK(edge CoverEdge, nu float64) (k, dk float64, err error) {
	if math.IsNaN(nu) || nu < -1 || nu > 0.5 {
		return 0, 0, outOfRange("nu")
	}
	if edge == CoverClamped {
		return coverClampedK, 0, nil
	}
	return coverFreeK * (3 + nu), coverFreeK, nil
}

func evCoverT(v []float64, edge CoverEdge) (eval, error) {
	p, a, s, e, nu := v[0], v[1], v[2], v[3], v[4]
	if err := needPos(p, "p"); err != nil {
		return eval{}, err
	}
	if err := needPos(a, "a"); err != nil {
		return eval{}, err
	}
	if err := needPos(s, "s"); err != nil {
		return eval{}, err
	}
	if err := needEff(e); err != nil {
		return eval{}, err
	}
	k, dk, err := coverK(edge, nu)
	if err != nil {
		return eval{}, err
	}
	w := s * e
	t := a * math.Sqrt(k*p/w)
	o := newEval(5, 1)
	o.v[0] = t
	o.g[0] = []float64{t / (2 * p), t / a, -t / (2 * s), -t / (2 * e), t * dk / (2 * k)}
	return finiteEval(o, "p")
}

func evCoverP(v []float64, edge CoverEdge) (eval, error) {
	t, a, s, e, nu := v[0], v[1], v[2], v[3], v[4]
	if err := needNonneg(t, "t"); err != nil {
		return eval{}, err
	}
	if err := needPos(a, "a"); err != nil {
		return eval{}, err
	}
	if err := needPos(s, "s"); err != nil {
		return eval{}, err
	}
	if err := needEff(e); err != nil {
		return eval{}, err
	}
	k, dk, err := coverK(edge, nu)
	if err != nil {
		return eval{}, err
	}
	w := s * e
	p := w * t * t / (k * a * a)
	o := newEval(5, 1)
	o.v[0] = p
	o.g[0] = []float64{2 * w * t / (k * a * a), -2 * p / a, p / s, p / e, -p * dk / k}
	return finiteEval(o, "t")
}

const spareReason = "a spare area is 0 at this thickness and has no single derivative"

func evOpening(v []float64) (eval, error) {
	d, tR, t, width, tN, tRN, height, extra := v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7]
	checks := []struct {
		f   func(float64, string) error
		x   float64
		arg string
	}{
		{needPos, d, "d"}, {needNonneg, tR, "t_r"}, {needPos, t, "t"}, {needFin, width, "width"},
	}
	for _, c := range checks {
		if err := c.f(c.x, c.arg); err != nil {
			return eval{}, err
		}
	}
	if width <= d {
		return eval{}, outOfRange("width")
	}
	for _, c := range []struct {
		x   float64
		arg string
	}{{tN, "t_n"}, {tRN, "t_rn"}, {height, "height"}, {extra, "extra"}} {
		if err := needNonneg(c.x, c.arg); err != nil {
			return eval{}, err
		}
	}
	o := newEval(8, 6)
	o.v[0] = d * tR
	o.g[0][0] = tR
	o.g[0][1] = d
	ds := t - tR
	dn := tN - tRN
	if ds > 0 {
		o.v[1] = (width - d) * ds
		o.g[1][0] = -ds
		o.g[1][1] = -(width - d)
		o.g[1][2] = width - d
		o.g[1][3] = ds
	}
	if dn > 0 {
		o.v[2] = 2 * height * dn
		o.g[2][4] = 2 * height
		o.g[2][5] = -2 * height
		o.g[2][6] = 2 * dn
	}
	o.v[3] = extra
	o.g[3][7] = 1
	o.v[4] = o.v[1] + o.v[2] + o.v[3]
	o.v[5] = o.v[4] - o.v[0]
	for i := 0; i < 8; i++ {
		o.g[4][i] = o.g[1][i] + o.g[2][i] + o.g[3][i]
		o.g[5][i] = o.g[4][i] - o.g[0][i]
	}
	if ds == 0 {
		o.na[1], o.na[4], o.na[5] = spareReason, spareReason, spareReason
	}
	if dn == 0 {
		o.na[2], o.na[4], o.na[5] = spareReason, spareReason, spareReason
	}
	return finiteEval(o, "d")
}

func evBolts(v []float64) (eval, error) {
	g, b, p, so, ss, sb := v[0], v[1], v[2], v[3], v[4], v[5]
	if err := needPos(g, "g"); err != nil {
		return eval{}, err
	}
	if err := needPos(b, "b"); err != nil {
		return eval{}, err
	}
	if err := needNonneg(p, "p"); err != nil {
		return eval{}, err
	}
	if err := needNonneg(so, "gasket_stress_operation"); err != nil {
		return eval{}, err
	}
	if err := needNonneg(ss, "gasket_stress_seating"); err != nil {
		return eval{}, err
	}
	if err := needPos(sb, "bolt_stress"); err != nil {
		return eval{}, err
	}
	pi := math.Pi
	q := pi / 4 // exact ratio 1/4 times pi
	o := newEval(6, 4)
	op := q*g*g*p + pi*b*g*so
	se := pi * b * g * ss
	o.v[0] = op
	o.g[0] = []float64{2*q*g*p + pi*b*so, pi * g * so, q * g * g, pi * b * g, 0, 0}
	o.v[1] = se
	o.g[1] = []float64{pi * b * ss, pi * g * ss, 0, 0, pi * b * g, 0}
	gov := se
	o.g[2] = append([]float64(nil), o.g[1]...)
	if op >= se {
		gov = op
		o.g[2] = append([]float64(nil), o.g[0]...)
	}
	o.v[2] = gov
	area := gov / sb
	o.v[3] = area
	for i := 0; i < 5; i++ {
		o.g[3][i] = o.g[2][i] / sb
	}
	o.g[3][5] = -area / sb
	if math.Abs(op-se) <= tieTol*gov {
		reason := "the operating and the seating load are equal here"
		o.na[2], o.na[3] = reason, reason
	}
	return finiteEval(o, "g")
}
