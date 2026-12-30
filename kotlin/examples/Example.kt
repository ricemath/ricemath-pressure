import com.ricemath.pressure.PressureException
import com.ricemath.pressure.kotlin.lameHoopStress
import com.ricemath.pressure.kotlin.measured
import java.util.Locale

fun main() {
    // A number gives a number: hoop stress at the bore of a thick cylinder, in Pa.
    val hoop = lameHoopStress(pI = 50e6, pO = 0.0, rI = 0.05, rO = 0.1, r = 0.05)
    println("hoop stress: %.6e Pa".format(Locale.ROOT, hoop))

    // A measured number has a standard deviation, and the result has one too.
    val u = lameHoopStress(
        pI = measured(50e6, 1e6), pO = measured(0.0), rI = measured(0.05),
        rO = measured(0.1), r = measured(0.05),
    )
    println("with uncertainty: %.6e Pa, standard deviation %.6e Pa".format(Locale.ROOT, u.value, u.stdDev))

    // A wrong input throws a PressureException with kind, argument and reason.
    try {
        lameHoopStress(pI = 50e6, pO = 0.0, rI = 0.05, rO = 0.1, r = 0.5)
    } catch (e: PressureException) {
        println("error kind: " + e.kind())
    }
}
