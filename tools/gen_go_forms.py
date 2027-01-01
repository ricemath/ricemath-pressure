"""Write go/forms_gen.go: the plain, U and Propagate forms of the Go functions of the later modules.

Usage: python3 tools/gen_go_forms.py [--check]
The signatures come from the table below, which follows src/cylinder.rs, src/external.rs, src/limit.rs and src/piping.rs.
"""
import csv
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "go" / "forms_gen.go"

# name, Go name, inputs (Go name, name in errors, range), extra params, eval call, outputs (None = one value)
EXT = {"ends": "EndCondition", "shape": "Shape", "criterion": "Criterion", "edge": "CoverEdge"}
SINGLE = [
    ("ThickCylinderAxialStress", [("pI", "p_i", "rAny"), ("pO", "p_o", "rAny"), ("rI", "r_i", "rPos"), ("rO", "r_o", "rPos"), ("nu", "nu", "rNu")], ["ends"], "evAxial", "v, ends"),
    ("LameRadialDisplacement", [("pI", "p_i", "rAny"), ("pO", "p_o", "rAny"), ("rI", "r_i", "rPos"), ("rO", "r_o", "rPos"), ("r", "r", "rPos"), ("eModulus", "E", "rPos"), ("nu", "nu", "rNu")], ["ends"], "evDisp", "v, ends"),
    ("ThinWallRequiredThickness", [("p", "p", "rPos"), ("r", "r", "rPos"), ("sigmaAllow", "sigma_allow", "rPos"), ("jointEfficiency", "joint_efficiency", "rEff")], ["shape"], "evThickness", "v, shape"),
    ("CompoundCylinderInterfacePressure", [("delta", "delta", "rPos"), ("rI", "r_i", "rPos"), ("rC", "r_c", "rPos"), ("rO", "r_o", "rPos"), ("eInner", "E_inner", "rPos"), ("nuInner", "nu_inner", "rNu"), ("eOuter", "E_outer", "rPos"), ("nuOuter", "nu_outer", "rNu")], [], "evFit", "v"),
    ("ExternalCollapseLong", [("e", "e", "rPos"), ("nu", "nu", "rNu"), ("t", "t", "rPos"), ("d", "d", "rPos")], [], "evLong", "v"),
    ("ExternalCollapseFinite", [("e", "e", "rPos"), ("nu", "nu", "rNu"), ("t", "t", "rPos"), ("d", "d", "rPos"), ("length", "length", "rPos")], [], "evFinite", "v"),
    ("ExternalStrainFactor", [("nu", "nu", "rNu"), ("d", "d", "rPos"), ("t", "t", "rPos"), ("length", "length", "rPos")], [], "evStrain", "v, -1", "noprop"),
    ("AutofrettagePressure", [("rI", "r_i", "rPos"), ("rO", "r_o", "rPos"), ("c", "c", "rPos"), ("sy", "sy", "rPos")], ["criterion"], "evAutofrettage", "v, criterion"),
    ("FullYieldPressure", [("rI", "r_i", "rPos"), ("rO", "r_o", "rPos"), ("sy", "sy", "rPos")], ["criterion"], "evFull", "v, criterion"),
    ("PipePressureThickness", [("p", "p", "rPos"), ("dO", "d_o", "rPos"), ("s", "s", "rPos")], [], "evPipeThickness", "v"),
    ("PipePressureThicknessSimple", [("p", "p", "rPos"), ("dO", "d_o", "rPos"), ("s", "s", "rPos")], [], "evPipeSimple", "v"),
    ("PipePressureFromThickness", [("t", "t", "rPos"), ("dO", "d_o", "rPos"), ("s", "s", "rPos")], [], "evPipePressure", "v"),
    ("PipeThicknessWithAllowances", [("t", "t", "rPos"), ("c", "c", "rPos")], [], "evPipeAllow", "v"),
    ("PipeOrderThickness", [("tM", "t_m", "rPos"), ("tol", "tol", "rEff")], [], "evPipeOrder", "v"),
    ("PipeBendingStress", [("mIn", "m_in", "rAny"), ("mOut", "m_out", "rAny"), ("iIn", "i_in", "rPos"), ("iOut", "i_out", "rPos"), ("z", "z", "rPos")], [], "evPipeBend", "v"),
    ("PipeTorsionStress", [("mT", "m_t", "rAny"), ("z", "z", "rPos")], [], "evPipeTorsion", "v"),
    ("PipeDisplacementStress", [("sA", "s_a", "rAny"), ("sB", "s_b", "rPos"), ("sT", "s_t", "rAny")], [], "evPipeDisp", "v"),
    ("PipeSustainedStress", [("p", "p", "rPos"), ("d", "d", "rPos"), ("t", "t", "rPos"), ("fAxial", "f_axial", "rAny"), ("mIn", "m_in", "rAny"), ("mOut", "m_out", "rAny"), ("mT", "m_t", "rAny"), ("iIn", "i_in", "rPos"), ("iOut", "i_out", "rPos"), ("area", "area", "rPos"), ("z", "z", "rPos")], [], "evPipeSustained", "v"),
    ("SaddleLongitudinalStress", [("m", "m", "rAny"), ("r", "r", "rPos"), ("t", "t", "rPos"), ("k1", "k1", "rPos")], [], "evSaddleLong", "v"),
    ("SaddleShearStress", [("shear", "v", "rAny"), ("r", "r", "rPos"), ("t", "t", "rPos")], [], "evSaddleShear", "v"),
]
MULTI = [
    ("ThinWallMembraneStresses", "Membrane", ["Hoop", "Axial", "Radial"], [("p", "p", "rAny"), ("r", "r", "rPos"), ("t", "t", "rPos")], ["shape", "ends"], "evMembrane", "v, shape, ends"),
    ("ThickCylinderBoreCheck", "BoreCheck", ["Radial", "Hoop", "Axial", "VonMises", "Tresca", "SafetyFactor"], [("pI", "p_i", "rAny"), ("pO", "p_o", "rAny"), ("rI", "r_i", "rPos"), ("rO", "r_o", "rPos"), ("nu", "nu", "rNu"), ("sy", "Sy", "rPos")], ["ends"], "evBore", "v, ends"),
    ("CompoundCylinderStresses", "CompoundStresses", ["Radial", "Hoop"], [("delta", "delta", "rPos"), ("pI", "p_i", "rAny"), ("pO", "p_o", "rAny"), ("rI", "r_i", "rPos"), ("rC", "r_c", "rPos"), ("rO", "r_o", "rPos"), ("eInner", "E_inner", "rPos"), ("nuInner", "nu_inner", "rNu"), ("eOuter", "E_outer", "rPos"), ("nuOuter", "nu_outer", "rNu"), ("r", "r", "rPos")], [], "evCompound", "v"),
    ("ThickCylinderThermalStress", "ThermalStresses", ["Radial", "Hoop", "Axial"], [("e", "e", "rPos"), ("alpha", "alpha", "rPos"), ("nu", "nu", "rNu"), ("rI", "r_i", "rPos"), ("rO", "r_o", "rPos"), ("dt", "dt", "rAny"), ("r", "r", "rPos")], [], "evThermal", "v"),
    ("PipeSustainedCheck", "SustainedCheck", ["Ratio", "Margin"], [("sL", "s_l", "rPos"), ("sH", "s_h", "rPos")], [], "evPipeCheck", "v"),
    ("SaddleBendingMoments", "SaddleMoments", ["Midspan", "Saddle"], [("q", "q", "rPos"), ("l", "l", "rPos"), ("r", "r", "rPos"), ("h", "h", "rPos"), ("a", "a", "rPos")], [], "evSaddleMoments", "v"),
    # The plain and U calls of the residual stresses are written by hand in go/limit.go (the criterion goes before r).
    ("AutofrettageResidualStresses", "RadialHoop", ["Radial", "Hoop"], [("rI", "r_i", "rPos"), ("rO", "r_o", "rPos"), ("c", "c", "rPos"), ("sy", "sy", "rPos"), ("r", "r", "rPos")], ["criterion"], "evResidual", "v, criterion", "propagate-only"),
]

PRSE = [("p", "p", "rNn"), ("r", "r", "rPos"), ("s", "s", "rPos"), ("e", "e", "rEff")]
TRSE = [("t", "t", "rNn")] + PRSE[1:]
HEAD = [("a", "a", "rPos"), ("b", "b", "rPos"), ("s", "s", "rPos"), ("e", "e", "rEff")]
THICK = [
    ("CylinderThicknessHoop", PRSE, [], "evCylHoopT", "v"),
    ("CylinderPressureHoop", TRSE, [], "evCylHoopP", "v"),
    ("CylinderThicknessAxial", PRSE, [], "evCylAxialT", "v"),
    ("CylinderPressureAxial", TRSE, [], "evCylAxialP", "v"),
    ("SphereThickness", PRSE, [], "evSphereT", "v"),
    ("SpherePressure", TRSE, [], "evSphereP", "v"),
    ("EllipsoidalHeadThickness", PRSE[:1] + HEAD, [], "evEllT", "v"),
    ("EllipsoidalHeadPressure", TRSE[:1] + HEAD, [], "evEllP", "v"),
    ("ConicalShellThickness", PRSE + [("alpha", "alpha", "rAngle")], [], "evConeT", "v"),
    ("ConicalShellPressure", TRSE + [("alpha", "alpha", "rAngle")], [], "evConeP", "v"),
    ("FlatCircularCoverThickness", [("p", "p", "rPos"), ("a", "a", "rPos"), ("s", "s", "rPos"), ("e", "e", "rEff"), ("nu", "nu", "rNu")], ["edge"], "evCoverT", "v, edge"),
    ("FlatCircularCoverPressure", [("t", "t", "rNn"), ("a", "a", "rPos"), ("s", "s", "rPos"), ("e", "e", "rEff"), ("nu", "nu", "rNu")], ["edge"], "evCoverP", "v, edge"),
]
SINGLE += THICK
MULTI += [
    ("EllipsoidalHeadStresses", "EllipsoidalHeadResult", ["Crown", "EquatorMeridian", "EquatorHoop"], [("p", "p", "rNn"), ("a", "a", "rPos"), ("b", "b", "rPos"), ("t", "t", "rPos")], [], "evEllStress", "v"),
    ("ConicalShellStresses", "ConicalShellResult", ["Hoop", "Meridian"], [("p", "p", "rNn"), ("r", "r", "rPos"), ("t", "t", "rPos"), ("alpha", "alpha", "rAngle")], [], "evConeStress", "v"),
    ("OpeningAreaBalance", "OpeningBalance", ["Removed", "Shell", "Nozzle", "Extra", "Spare", "Difference"], [("d", "d", "rPos"), ("tR", "t_r", "rNn"), ("t", "t", "rPos"), ("width", "width", "rPos"), ("tN", "t_n", "rNn"), ("tRN", "t_rn", "rNn"), ("height", "height", "rNn"), ("extra", "extra", "rNn")], [], "evOpening", "v"),
    ("FlangeBoltLoads", "FlangeBoltResult", ["Operating", "Seating", "Governing", "BoltArea"], [("g", "g", "rPos"), ("b", "b", "rPos"), ("p", "p", "rNn"), ("gasketStressOperation", "gasket_stress_operation", "rNn"), ("gasketStressSeating", "gasket_stress_seating", "rNn"), ("boltStress", "bolt_stress", "rPos")], [], "evBolts", "v"),
]


def lst(items):
    return ", ".join(items)


def common(ins, extras):
    ex = "".join(f", {e} {EXT[e]}" for e in extras)
    exargs = "".join(f", {e}" for e in extras)
    names = "{" + lst(f'"{i[1]}"' for i in ins) + "}"
    ranges = "{" + lst(i[2] for i in ins) + "}"
    return ex, exargs, names, ranges


def single(s):
    go, ins, extras, ev, call = s[:5]
    noprop = len(s) > 5
    ex, exargs, names, ranges = common(ins, extras)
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
    go, typ, fields, ins, extras, ev, call = m[:7]
    prop_only = len(m) > 7
    ex, exargs, names, ranges = common(ins, extras)
    arglist = lst(i[0] for i in ins)
    fl = "\n".join(f"\t{f} float64" for f in fields)
    fu = "\n".join(f"\t{f} Field" for f in fields)
    assign = ", ".join(f"{f}: out.v[{k}]" for k, f in enumerate(fields))
    assignu = ", ".join(f"{f}: res.Outputs[{k}]" for k, f in enumerate(fields))
    head = "" if prop_only else f"""// {go} is the plain call. Inputs in the order of the argument list, SI units.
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

"""
    return f"""
// {typ} is the result of {go} in Pa (or the unit of the field).
type {typ} struct {{
{fl}
}}

// {typ}U is the result of {go}U: each field has a standard deviation, or an unavailable error.
type {typ}U struct {{
{fu}
}}

{head}// {go}Propagate takes values, standard deviations and an optional correlation matrix (nil for none).
// The outputs are in the order of the fields of {typ}; the gradient has one row for each output.
func {go}Propagate(values, stdDevs []float64, correlation [][]float64{ex}) (PropagatedSet, error) {{
	return propagateSet([]string{names}, []rng{ranges},
		func(v []float64) (eval, error) {{ return {ev}({call}) }}, values, stdDevs, correlation)
}}
"""



BATCH = {
    "CylinderPressureHoop", "CylinderThicknessHoop", "PipeBendingStress",
    "PipeDisplacementStress", "PipePressureThickness", "PipePressureThicknessSimple",
    "SaddleLongitudinalStress", "SaddleShearStress",
}


def batch(entry):
    """Generate caller-owned slice wrappers with scalar evaluation and first-element errors."""
    name, ins = entry[:2]
    args = [i[0] for i in ins]
    checks = "\n".join(
        f'\tif len({a}) != len(out) {{ return nil, &BatchError{{Argument: "{key}", Expected: len(out), Found: len({a})}} }}'
        for a, key, _ in ins
    )
    call = lst(f"{a}[i]" for a in args)
    return f"""
// {name}Batch writes {name} for each element into out, in the same SI units.
// All slices must have equal length; a mismatch writes nothing. Invalid elements
// become NaN; evaluation continues and the first ElementError is returned.
// Output may alias an input slice only when both start at the same element.
func {name}Batch({lst(args + ["out"])} []float64) (*ElementError, error) {{
{checks}
    var first *ElementError
    for i := range out {{
        value, err := {name}({call})
        if err != nil {{
            value = math.NaN()
            if first == nil {{ first = &ElementError{{Index: i, Err: err}} }}
        }}
        out[i] = value
    }}
    return first, nil
}}
"""


def settings_data():
    """Read defaults and their citations from the repository's settings tables."""
    with (ROOT / "spec/constants.tsv").open() as source:
        constants = list(csv.DictReader(source, delimiter="\t"))
    with (ROOT / "spec/settings.tsv").open() as source:
        settings = list(csv.DictReader(source, delimiter="\t"))
    out = ['// Code generated by tools/gen_go_forms.py; DO NOT EDIT.\n\npackage pressure\n']
    out.append('var constantNames = [...]string{')
    out.extend(f'"{r["field"]}",' for r in constants)
    out.append('}\n// SettingsDefault returns a fresh copy of the cited CODATA 2022 constants.\nfunc SettingsDefault() Settings { return Settings{setKey: "codata2022", values: [6]Measured{')
    out.extend(f'{{Value: {r["value"]}, StdDev: {r["sd"]}}},' for r in constants)
    out.append('}} }\nvar constantCitations = [...]string{')
    out.extend(f'"{r["source"]}, {r["locator"]}; read: direct",' for r in constants)
    out.append('}\nvar settingsMetadata = [...]SettingInfo{')
    out.extend(
        f'{{Key: "{r["key"]}", Unit: "", Citation: "{r["citation"]}", Locator: "", Exact: false, Text: "{r["text"]}"}},'
        for r in settings
    )
    out.append('}')
    return subprocess.run(["gofmt"], input="\n".join(out), capture_output=True, text=True, check=True).stdout


def build():
    out = ["// Code generated by tools/gen_go_forms.py; DO NOT EDIT.\n\npackage pressure\n\nimport \"math\"\n"]
    for s in SINGLE:
        out.append(single(s))
    for m in MULTI:
        out.append(multi(m))
    for entry in SINGLE:
        if entry[0] in BATCH:
            out.append(batch(entry))
    text = "".join(out)
    return subprocess.run(["gofmt"], input=text, capture_output=True, text=True, check=True).stdout


if __name__ == "__main__":
    outputs = {OUT: build(), ROOT / "go/settings_data_gen.go": settings_data()}
    for path, text in outputs.items():
        if "--check" in sys.argv:
            if not path.exists() or path.read_text() != text:
                sys.exit(f"{path.relative_to(ROOT)} differs from tools/gen_go_forms.py output; run it without --check")
        else:
            path.write_text(text)
