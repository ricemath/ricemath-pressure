// Package pressure is a pure Go port of the ricemath-pressure Rust crate.
package pressure

import (
	"errors"
	"fmt"
)

// Kind tells which rule an Error broke.
type Kind int

// The kinds of error. They match the codes of the C header.
const (
	KindOutOfRange     Kind = 1
	KindNotFinite      Kind = 2
	KindBadSetting     Kind = 3
	KindBadStdDev      Kind = 10
	KindBadCorrelation Kind = 11
	KindUnavailable    Kind = 12
)

// Error is the error of every function. Name is the argument (or setting, or reason).
type Error struct {
	Kind Kind
	Name string
}

// Sentinels for errors.Is: errors.Is(err, pressure.ErrOutOfRange).
var (
	ErrOutOfRange     = &Error{Kind: KindOutOfRange}
	ErrNotFinite      = &Error{Kind: KindNotFinite}
	ErrBadSetting     = &Error{Kind: KindBadSetting}
	ErrBadStdDev      = &Error{Kind: KindBadStdDev}
	ErrBadCorrelation = &Error{Kind: KindBadCorrelation}
	ErrUnavailable    = &Error{Kind: KindUnavailable}
)

// Error gives the text of the error.
func (e *Error) Error() string {
	switch e.Kind {
	case KindOutOfRange:
		return fmt.Sprintf("argument `%s` is outside its range", e.Name)
	case KindNotFinite:
		return fmt.Sprintf("the result is not finite for argument `%s`", e.Name)
	case KindBadSetting:
		return fmt.Sprintf("setting `%s` is not valid", e.Name)
	case KindBadStdDev:
		if e.Name == "" {
			return "std_dev is negative, infinite or NaN"
		}
		return fmt.Sprintf("std_dev of input `%s` is negative, infinite or NaN", e.Name)
	case KindBadCorrelation:
		return "correlation matrix " + e.Name
	case KindUnavailable:
		return "unavailable: " + e.Name
	}
	return "unknown error"
}

// Is makes errors.Is compare the kind only.
func (e *Error) Is(target error) bool {
	var t *Error
	return errors.As(target, &t) && t.Kind == e.Kind
}

func outOfRange(arg string) error { return &Error{Kind: KindOutOfRange, Name: arg} }
func notFinite(arg string) error  { return &Error{Kind: KindNotFinite, Name: arg} }
