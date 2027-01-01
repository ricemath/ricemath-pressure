package pressure

import "testing"

func TestPropagateUncertaintyOverflow(t *testing.T) {
	got, err := propagate([]float64{1e200, 1}, []float64{0, 1}, nil)
	if err != nil || got != 1 {
		t.Fatalf("zero deviation case: got %g, err %v", got, err)
	}
	got, err = propagate([]float64{1e200, 1e200}, []float64{1, 1}, [][]float64{{1, -0.5}, {-0.5, 1}})
	if err != nil || got != 1e200 {
		t.Fatalf("negative correlation case: got %g, err %v", got, err)
	}
	got, err = propagate([]float64{3, 4}, []float64{1, 1}, nil)
	if err != nil || got != 5 {
		t.Fatalf("ordinary case: got %g, err %v", got, err)
	}
}
