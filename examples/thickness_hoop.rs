//! Wall thickness of a cylinder for an internal pressure, with the uncertainty of the result.
#![expect(
    clippy::unwrap_used,
    clippy::print_stdout,
    reason = "an example: it prints its result and stops on a bad input"
)]

use ricemath_pressure::Measured;
use ricemath_pressure::thickness::cylinder_thickness_hoop_u;

fn main() {
    let pressure = Measured::new(2e6, 1e5).unwrap(); // 2 MPa +/- 0.1 MPa
    let radius = Measured::new(0.5, 1e-3).unwrap(); // 500 mm +/- 1 mm
    let stress = Measured::exact(138e6);
    let efficiency = Measured::exact(0.85);
    let wall = cylinder_thickness_hoop_u(pressure, radius, stress, efficiency).unwrap();
    println!(
        "t = {:.3} mm +/- {:.3} mm",
        wall.value * 1e3,
        wall.std_dev * 1e3
    );
}
