package pressure

import "fmt"

// BatchError reports unequal slice lengths. No output is written on this error.
type BatchError struct {
	Argument        string
	Expected, Found int
}

func (e *BatchError) Error() string {
	return fmt.Sprintf("slice of argument `%s` has length %d, the result slice has length %d", e.Argument, e.Found, e.Expected)
}

// ElementError reports the first invalid element; its output is NaN.
// Other valid elements are still evaluated.
type ElementError struct {
	Index int
	Err   error
}

func (e *ElementError) Error() string { return fmt.Sprintf("element %d: %v", e.Index, e.Err) }

// Unwrap exposes the scalar error for errors.Is and errors.As.
func (e *ElementError) Unwrap() error { return e.Err }
