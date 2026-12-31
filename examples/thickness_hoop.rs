//! Wall thickness of a cylinder for an internal pressure, with the uncertainty of the result.

use ricemath_pressure::Measured;
use ricemath_pressure::thickness::cylinder_thickness_hoop_u;

fn main() -> Result<(), Box<dyn core::error::Error>> {
    let pressure = Measured::new(2e6, 1e5)?; // 2 MPa +/- 0.1 MPa
    let radius = Measured::new(0.5, 1e-3)?; // 500 mm +/- 1 mm
    let stress = Measured::exact(138e6);
    let efficiency = Measured::exact(0.85);
    let wall = cylinder_thickness_hoop_u(pressure, radius, stress, efficiency)?;
    use std::io::Write as _;
    writeln!(
        std::io::stdout(),
        "t = {:.3} mm +/- {:.3} mm",
        wall.value * 1e3,
        wall.std_dev * 1e3
    )?;
    Ok(())
}
