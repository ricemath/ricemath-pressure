package pressure

import "math"

// Measured is a value with a standard deviation. A zero standard deviation is an exact number.
type Measured struct {
	Value, StdDev float64
}

// NewMeasured makes a Measured. The standard deviation must be finite and not negative.
func NewMeasured(value, stdDev float64) (Measured, error) {
	if math.IsNaN(stdDev) || math.IsInf(stdDev, 0) || stdDev < 0 {
		return Measured{}, &Error{Kind: KindBadStdDev}
	}
	return Measured{Value: value, StdDev: stdDev}, nil
}

// Exact makes a Measured with standard deviation 0.
func Exact(value float64) Measured { return Measured{Value: value} }

// Uncertain is a result with its standard deviation.
type Uncertain struct {
	Value, StdDev float64
	// Warning is empty, or "near_limit:<input>" when an input is within 2 standard deviations of its limit.
	Warning string
}

// Propagated is the result of a Propagate function: the output and its full gradient.
type Propagated struct {
	Output   Uncertain
	Gradient []float64
}

// eval is the value of one function and its gradient for each output.
type eval struct {
	v []float64
	g [][]float64
	// na is empty, or one reason for each output that has no derivative.
	na []string
}

func finiteEval(e eval, arg string) (eval, error) {
	for i := range e.v {
		if math.IsNaN(e.v[i]) || math.IsInf(e.v[i], 0) {
			return eval{}, notFinite(arg)
		}
		for _, x := range e.g[i] {
			if math.IsNaN(x) || math.IsInf(x, 0) {
				return eval{}, notFinite(arg)
			}
		}
	}
	return e, nil
}

// checkCorrelation refuses a matrix that is not symmetric, has a diagonal other than 1,
// or is not positive semidefinite.
func checkCorrelation(r [][]float64, n int) error {
	if len(r) != n {
		return &Error{Kind: KindBadCorrelation, Name: "has the wrong size"}
	}
	for i := range r {
		if len(r[i]) != n {
			return &Error{Kind: KindBadCorrelation, Name: "has the wrong size"}
		}
	}
	const tol = 1e-12
	for i := 0; i < n; i++ {
		if math.Abs(r[i][i]-1) > tol {
			return &Error{Kind: KindBadCorrelation, Name: "has a diagonal other than 1"}
		}
		for j := 0; j < i; j++ {
			if math.IsNaN(r[i][j]) || math.Abs(r[i][j]-r[j][i]) > tol {
				return &Error{Kind: KindBadCorrelation, Name: "is not symmetric"}
			}
		}
	}
	// Cholesky with a small allowance for a semidefinite matrix.
	l := make([][]float64, n)
	for i := range l {
		l[i] = make([]float64, n)
	}
	for i := 0; i < n; i++ {
		for j := 0; j <= i; j++ {
			s := r[i][j]
			for k := 0; k < j; k++ {
				s -= l[i][k] * l[j][k]
			}
			if i == j {
				if s < -1e-9 {
					return &Error{Kind: KindBadCorrelation, Name: "is not positive semidefinite"}
				}
				l[i][i] = math.Sqrt(math.Max(s, 0))
			} else if l[j][j] > 1e-12 {
				l[i][j] = s / l[j][j]
			} else if math.Abs(s) > 1e-9 {
				return &Error{Kind: KindBadCorrelation, Name: "is not positive semidefinite"}
			}
		}
	}
	return nil
}

func checkStdDevs(names []string, sd []float64) error {
	for i, s := range sd {
		if math.IsNaN(s) || math.IsInf(s, 0) || s < 0 {
			return &Error{Kind: KindBadStdDev, Name: names[i]}
		}
	}
	return nil
}

// propagate gives the standard deviation of output o: sqrt(sum g_i g_j u_i u_j r_ij).
func propagate(g, sd []float64, r [][]float64) (float64, error) {
	n := len(g)
	var v float64
	for i := 0; i < n; i++ {
		for j := 0; j < n; j++ {
			rij := 0.0
			switch {
			case i == j:
				rij = 1
			case r != nil:
				rij = r[i][j]
			}
			if sd[i] != 0 && sd[j] != 0 && rij != 0 {
				v += g[i] * g[j] * sd[i] * sd[j] * rij
			}
		}
	}
	s := 0.0
	if !math.IsNaN(v) && !math.IsInf(v, 0) {
		if v > 0 {
			s = math.Sqrt(v)
		}
	} else {
		m := 0.0
		for i := 0; i < n; i++ {
			m = math.Max(m, math.Abs(g[i]*sd[i]))
		}
		if math.IsInf(m, 0) || math.IsNaN(m) {
			return 0, &Error{Kind: KindUnavailable, Name: "the standard deviation is not finite"}
		}
		var scaled float64
		for i := 0; i < n; i++ {
			for j := 0; j < n; j++ {
				rij := 0.0
				switch {
				case i == j:
					rij = 1
				case r != nil:
					rij = r[i][j]
				}
				if g[i]*sd[i] != 0 && g[j]*sd[j] != 0 && rij != 0 {
					scaled += ((g[i] * sd[i]) / m) * ((g[j] * sd[j]) / m) * rij
				}
			}
		}
		if scaled > 0 {
			s = m * math.Sqrt(scaled)
		}
	}
	if math.IsNaN(s) || math.IsInf(s, 0) {
		return 0, &Error{Kind: KindUnavailable, Name: "the standard deviation is not finite"}
	}
	return s, nil
}

// propagateOne is the shared body of a Propagate form with one output.
func propagateOne(names []string, f func([]float64) (eval, error), idx int, values, sd []float64, r [][]float64) (Propagated, error) {
	if err := checkStdDevs(names, sd); err != nil {
		return Propagated{}, err
	}
	if r != nil {
		if err := checkCorrelation(r, len(values)); err != nil {
			return Propagated{}, err
		}
	}
	e, err := f(values)
	if err != nil {
		return Propagated{}, err
	}
	s, err := propagate(e.g[idx], sd, r)
	if err != nil {
		return Propagated{}, err
	}
	return Propagated{Output: Uncertain{Value: e.v[idx], StdDev: s}, Gradient: e.g[idx]}, nil
}

func measuredParts(m []Measured) (values, sd []float64) {
	values = make([]float64, len(m))
	sd = make([]float64, len(m))
	for i, x := range m {
		values[i], sd[i] = x.Value, x.StdDev
	}
	return values, sd
}
