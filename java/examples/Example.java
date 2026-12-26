import com.ricemath.pressure.Measured;
import com.ricemath.pressure.Pressure;
import com.ricemath.pressure.PressureException;
import com.ricemath.pressure.Uncertain;

public final class Example {
    public static void main(String[] args) {
        // A number gives a number: hoop stress at the bore of a thick cylinder, in Pa.
        double hoop = Pressure.lameHoopStress(50e6, 0, 0.05, 0.1, 0.05);
        System.out.printf("hoop stress: %.6e Pa%n", hoop);

        // A Measured argument gives an uncertain result.
        Uncertain u = Pressure.lameHoopStress(new Measured(50e6, 1e6), Measured.exact(0), Measured.exact(0.05),
            Measured.exact(0.1), Measured.exact(0.05));
        System.out.printf("with uncertainty: %.6e Pa, standard deviation %.6e Pa%n", u.value(), u.stdDev());

        // A wrong input gives a PressureException with kind, argument and reason.
        try {
            Pressure.lameHoopStress(50e6, 0, 0.05, 0.1, 0.5);
        } catch (PressureException e) {
            System.out.println("error kind: " + e.kind());
        }
    }
}
