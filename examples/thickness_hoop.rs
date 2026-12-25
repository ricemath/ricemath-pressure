//! Wall thickness of a cylinder for an internal pressure, with the uncertainty of the result.
use ricemath_pressure::thickness::cylinder_thickness_hoop_u;
use ricemath_pressure::Measured;

fn main() {
    let p = Measured::new(2e6, 1e5).unwrap(); // 2 MPa +/- 0.1 MPa
    let r = Measured::new(0.5, 1e-3).unwrap(); // 500 mm +/- 1 mm
    let s = Measured::exact(138e6);
    let e = Measured::exact(0.85);
    let t = cylinder_thickness_hoop_u(p, r, s, e).unwrap();
    println!("t = {:.3} mm +/- {:.3} mm", t.value * 1e3, t.std_dev * 1e3);
}
