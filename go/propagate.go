package pressure

import "math"

type rng [2]float64

var (
	rAny = rng{math.Inf(-1), math.Inf(1)}
	rPos = rng{0, math.Inf(1)}
	rNu  = rng{-1, 0.5}
	rEff = rng{0, 1}
)

// Field is one output of a function with several outputs: the value with its standard deviation,
// or Err (an unavailable error) where the standard deviation does not exist.
type Field struct {
	Uncertain
	Err error
}

// PropagatedSet is the result of a Propagate form with several outputs: the outputs in the
// order of the fields of the plain result, and for each output the gradient over the inputs.
type PropagatedSet struct {
	Outputs  []Field
	Gradient [][]float64
}

// first gives the first output as a Propagated value.
func (s PropagatedSet) first() (Propagated, error) {
	if s.Outputs[0].Err != nil {
		return Propagated{}, s.Outputs[0].Err
	}
	return Propagated{Output: s.Outputs[0].Uncertain, Gradient: s.Gradient[0]}, nil
}

func nearLimit(names []string, ranges []rng, values, sd []float64) string {
	for i := range values {
		s := sd[i]
		if s > 0 && (values[i]-2*s < ranges[i][0] || values[i]+2*s > ranges[i][1]) {
			return "near_limit:" + names[i]
		}
	}
	return ""
}

// propagateSet is the shared body of the Propagate forms of the later modules.
func propagateSet(names []string, ranges []rng, f func([]float64) (eval, error), values, sd []float64, r [][]float64) (PropagatedSet, error) {
	if err := checkStdDevs(names, sd); err != nil {
		return PropagatedSet{}, err
	}
	if r != nil {
		if err := checkCorrelation(r, len(values)); err != nil {
			return PropagatedSet{}, err
		}
	}
	e, err := f(values)
	if err != nil {
		return PropagatedSet{}, err
	}
	warn := nearLimit(names, ranges, values, sd)
	anySD := false
	for _, s := range sd {
		anySD = anySD || s > 0
	}
	out := make([]Field, len(e.v))
	for k := range e.v {
		if len(e.na) > k && e.na[k] != "" {
			if anySD {
				out[k].Err = &Error{Kind: KindUnavailable, Name: e.na[k]}
			} else {
				out[k].Uncertain = Uncertain{Value: e.v[k], Warning: warn}
			}
			continue
		}
		s, err := propagate(e.g[k], sd, r)
		if err != nil {
			out[k].Err = err
			continue
		}
		out[k].Uncertain = Uncertain{Value: e.v[k], StdDev: s, Warning: warn}
	}
	return PropagatedSet{Outputs: out, Gradient: e.g}, nil
}

// dual is a number with its derivatives for the inputs (forward mode).
type dual struct {
	v float64
	d []float64
}

func dconst(n int, v float64) dual { return dual{v, make([]float64, n)} }

func dvar(n int, v float64, i int) dual {
	x := dconst(n, v)
	x.d[i] = 1
	return x
}

func (a dual) chain(v, slope float64) dual {
	d := make([]float64, len(a.d))
	for i := range d {
		d[i] = a.d[i] * slope
	}
	return dual{v, d}
}

func (a dual) sqrt() dual {
	s := math.Sqrt(a.v)
	return a.chain(s, 0.5/s)
}

func (a dual) add(b dual) dual {
	d := make([]float64, len(a.d))
	for i := range d {
		d[i] = a.d[i] + b.d[i]
	}
	return dual{a.v + b.v, d}
}

func (a dual) sub(b dual) dual {
	d := make([]float64, len(a.d))
	for i := range d {
		d[i] = a.d[i] - b.d[i]
	}
	return dual{a.v - b.v, d}
}

func (a dual) mul(b dual) dual {
	d := make([]float64, len(a.d))
	for i := range d {
		d[i] = a.d[i]*b.v + a.v*b.d[i]
	}
	return dual{a.v * b.v, d}
}

func (a dual) div(b dual) dual {
	q := a.v / b.v
	d := make([]float64, len(a.d))
	for i := range d {
		d[i] = (a.d[i] - q*b.d[i]) / b.v
	}
	return dual{q, d}
}
