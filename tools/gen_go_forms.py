#!/usr/bin/env python3
"""Write go/forms_gen.go: the plain, U and Propagate forms of the Go functions of the later modules.

Usage: tools/gen_go_forms.py [--check]
The signatures come from the table below, which follows src/cylinder.rs and src/external.rs.
"""
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "go" / "forms_gen.go"

# name, Go name, inputs (Go name, name in errors, range), extra params, eval call, outputs (None = one value)
EXT = {"ends": "EndCondition", "shape": "Shape"}
SINGLE = [
    ("ThickCylinderAxialStress", [("pI", "p_i", "rAny"), ("pO", "p_o", "rAny"), ("rI", "r_i", "rPos"), ("rO", "r_o", "rPos"), ("nu", "nu", "rNu")], ["ends"], "evAxial", "v, ends"),
    ("LameRadialDisplacement", [("pI", "p_i", "rAny"), ("pO", "p_o", "rAny"), ("rI", "r_i", "rPos"), ("rO", "r_o", "rPos"), ("r", "r", "rPos"), ("eModulus", "E", "rPos"), ("nu", "nu", "rNu")], ["ends"], "evDisp", "v, ends"),
    ("ThinWallRequiredThickness", [("p", "p", "rPos"), ("r", "r", "rPos"), ("sigmaAllow", "sigma_allow", "rPos"), ("jointEfficiency", "joint_efficiency", "rEff")], ["shape"], "evThickness", "v, shape"),
    ("CompoundCylinderInterfacePressure", [("delta", "delta", "rPos"), ("rI", "r_i", "rPos"), ("rC", "r_c", "rPos"), ("rO", "r_o", "rPos"), ("eInner", "E_inner", "rPos"), ("nuInner", "nu_inner", "rNu"), ("eOuter", "E_outer", "rPos"), ("nuOuter", "nu_outer", "rNu")], [], "evFit", "v"),
    ("ExternalCollapseLong", [("e", "e", "rPos"), ("nu", "nu", "rNu"), ("t", "t", "rPos"), ("d", "d", "rPos")], [], "evLong", "v"),
    ("ExternalCollapseFinite", [("e", "e", "rPos"), ("nu", "nu", "rNu"), ("t", "t", "rPos"), ("d", "d", "rPos"), ("length", "length", "rPos")], [], "evFinite", "v"),
    ("ExternalStrainFactor", [("nu", "nu", "rNu"), ("d", "d", "rPos"), ("t", "t", "rPos"), ("length", "length", "rPos")], [], "evStrain", "v, -1", "noprop"),
]
MULTI = [
    ("ThinWallMembraneStresses", "Membrane", ["Hoop", "Axial", "Radial"], [("p", "p", "rAny"), ("r", "r", "rPos"), ("t", "t", "rPos")], ["shape", "ends"], "evMembrane", "v, shape, ends"),
    ("ThickCylinderBoreCheck", "BoreCheck", ["Radial", "Hoop", "Axial", "VonMises", "Tresca", "SafetyFactor"], [("pI", "p_i", "rAny"), ("pO", "p_o", "rAny"), ("rI", "r_i", "rPos"), ("rO", "r_o", "rPos"), ("nu", "nu", "rNu"), ("sy", "Sy", "rPos")], ["ends"], "evBore", "v, ends"),
    ("CompoundCylinderStresses", "CompoundStresses", ["Radial", "Hoop"], [("delta", "delta", "rPos"), ("pI", "p_i", "rAny"), ("pO", "p_o", "rAny"), ("rI", "r_i", "rPos"), ("rC", "r_c", "rPos"), ("rO", "r_o", "rPos"), ("eInner", "E_inner", "rPos"), ("nuInner", "nu_inner", "rNu"), ("eOuter", "E_outer", "rPos"), ("nuOuter", "nu_outer", "rNu"), ("r", "r", "rPos")], [], "evCompound", "v"),
]


def lst(items):
    return ", ".join(items)


def common(go, ins, extras, ev, call, names_var):
    n = len(ins)
    ex = "".join(f", {e} {EXT[e]}" for e in extras)
    exargs = "".join(f", {e}" for e in extras)
    names = "{" + lst(f'"{i[1]}"' for i in ins) + "}"
    ranges = "{" + lst(i[2] for i in ins) + "}"
    return n, ex, exargs, names, ranges


def single(s):
    go, ins, extras, ev, call = s[:5]
    noprop = len(s) > 5
    n, ex, exargs, names, ranges = common(go, ins, extras, ev, call, None)
    arglist = lst(i[0] for i in ins)
    t = f"""
// {go} is the plain call. Inputs in the order of the argument list, SI units.
func {go}({arglist} float64{ex}) (float64, error) {{
	v := []float64{{{arglist}}}
	out, rerr := {ev}({call})
	if rerr != nil {{
		return 0, rerr
	}}
	return out.v[0], nil
}}

// {go}U is {go} with measured inputs.
func {go}U({arglist} Measured{ex}) (Uncertain, error) {{
	values, sd := measuredParts([]Measured{{{arglist}}})
	res, rerr := {go}Propagate(values, sd, nil{exargs})
	return res.Output, rerr
}}
"""
    if not noprop:
        t += f"""
// {go}Propagate takes values, standard deviations and an optional correlation matrix (nil for none)
// and gives the output with its gradient.
func {go}Propagate(values, stdDevs []float64, correlation [][]float64{ex}) (Propagated, error) {{
	set, rerr := propagateSet([]string{names}, []rng{ranges},
		func(v []float64) (eval, error) {{ return {ev}({call}) }}, values, stdDevs, correlation)
	if rerr != nil {{
		return Propagated{{}}, rerr
	}}
	return set.first()
}}
"""
    return t


def multi(m):
    go, typ, fields, ins, extras, ev, call = m
    n, ex, exargs, names, ranges = common(go, ins, extras, ev, call, None)
    arglist = lst(i[0] for i in ins)
    fl = "\n".join(f"\t{f} float64" for f in fields)
    fu = "\n".join(f"\t{f} Field" for f in fields)
    assign = ", ".join(f"{f}: out.v[{k}]" for k, f in enumerate(fields))
    assignu = ", ".join(f"{f}: res.Outputs[{k}]" for k, f in enumerate(fields))
    return f"""
// {typ} is the result of {go} in Pa (or the unit of the field).
type {typ} struct {{
{fl}
}}

// {typ}U is the result of {go}U: each field has a standard deviation, or an unavailable error.
type {typ}U struct {{
{fu}
}}

// {go} is the plain call. Inputs in the order of the argument list, SI units.
func {go}({arglist} float64{ex}) ({typ}, error) {{
	v := []float64{{{arglist}}}
	out, rerr := {ev}({call})
	if rerr != nil {{
		return {typ}{{}}, rerr
	}}
	return {typ}{{{assign}}}, nil
}}

// {go}U is {go} with measured inputs.
func {go}U({arglist} Measured{ex}) ({typ}U, error) {{
	values, sd := measuredParts([]Measured{{{arglist}}})
	res, rerr := {go}Propagate(values, sd, nil{exargs})
	if rerr != nil {{
		return {typ}U{{}}, rerr
	}}
	return {typ}U{{{assignu}}}, nil
}}

// {go}Propagate takes values, standard deviations and an optional correlation matrix (nil for none).
// The outputs are in the order of the fields of {typ}; the gradient has one row for each output.
func {go}Propagate(values, stdDevs []float64, correlation [][]float64{ex}) (PropagatedSet, error) {{
	return propagateSet([]string{names}, []rng{ranges},
		func(v []float64) (eval, error) {{ return {ev}({call}) }}, values, stdDevs, correlation)
}}
"""


def build():
    out = ["// Code generated by tools/gen_go_forms.py; DO NOT EDIT.\n\npackage pressure\n"]
    for s in SINGLE:
        out.append(single(s))
    for m in MULTI:
        out.append(multi(m))
    text = "".join(out)
    return subprocess.run(["gofmt"], input=text, capture_output=True, text=True, check=True).stdout


if __name__ == "__main__":
    text = build()
    if "--check" in sys.argv:
        if not OUT.exists() or OUT.read_text() != text:
            sys.exit("go/forms_gen.go differs from tools/gen_go_forms.py output; run it without --check")
        sys.exit(0)
    OUT.write_text(text)
