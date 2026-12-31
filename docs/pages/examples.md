# Worked examples

These examples use pressure calculations from common vessel and pipe work. All inputs use SI units.

## Size a cylinder wall

A cylinder has a pressure of 2 MPa, a radius of 0.5 m, an allowable stress of 138 MPa and a joint efficiency of 0.85. The calculation gives the required wall thickness.

```rust
use ricemath_pressure::thickness::cylinder_thickness_hoop;
fn main() {
let thickness_m = cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85).unwrap();
println!("wall = {:.3} mm", thickness_m * 1e3);
}
```

```python
import pyrmathpressure as rm
thickness_m = rm.cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85)
print(f"wall = {thickness_m * 1e3:.3f} mm")
```

```text
# output
wall = 8.598 mm
```

This is the calculated thickness for the stated inputs; it does not show that a vessel meets a code.

## Check stress at a cylinder bore

A thick cylinder has inner and outer radii of 0.05 m and 0.1 m. Its inner pressure is 50 MPa and its outer pressure is zero. The bore hoop stress follows from the thick-cylinder equation.

```rust
use ricemath_pressure::cylinder::lame_hoop_stress;
fn main() {
let stress_pa = lame_hoop_stress(50e6, 0.0, 0.05, 0.1, 0.05).unwrap();
println!("bore hoop stress = {:.2} MPa", stress_pa / 1e6);
}
```

```python
import pyrmathpressure as rm
stress_pa = rm.lame_hoop_stress(50e6, 0.0, 0.05, 0.1, 0.05)
print(f"bore hoop stress = {stress_pa / 1e6:.2f} MPa")
```

```text
# output
bore hoop stress = 83.33 MPa
```

The value is the hoop stress at the inner surface for this idealized cylinder.

## Find a pipe pressure wall thickness

A pipe has an outer diameter of 0.1 m, an internal pressure of 1 MPa and an allowable stress of 100 MPa. The result is the pressure wall thickness before allowances.

```rust
use ricemath_pressure::piping::pipe_pressure_thickness;
fn main() {
let thickness_m = pipe_pressure_thickness(1e6, 0.1, 1e8).unwrap();
println!("pressure wall = {:.3} mm", thickness_m * 1e3);
}
```

```python
import pyrmathpressure as rm
thickness_m = rm.pipe_pressure_thickness(1e6, 0.1, 1e8)
print(f"pressure wall = {thickness_m * 1e3:.3f} mm")
```

```text
# output
pressure wall = 0.498 mm
```

Use this result as the pressure component when you account for corrosion, manufacturing and other required allowances.
