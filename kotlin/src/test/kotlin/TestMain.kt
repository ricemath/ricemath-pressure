import com.ricemath.pressure.Measured
import com.ricemath.pressure.PressureException
import com.ricemath.pressure.Settings
import com.ricemath.pressure.Uncertain
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.PrintStream
import java.lang.reflect.InvocationTargetException
import java.lang.reflect.Method
import java.util.Locale

private const val WRAPPER = "com.ricemath.pressure.kotlin.PressureKt"

private fun root(): File {
    var dir: File? = File("").absoluteFile
    while (dir != null && !File(dir, "capi/include/ricemath_pressure.h").isFile) dir = dir.parentFile
    return dir ?: throw IllegalStateException("run the tests inside the repository")
}

private fun lines(path: String): List<String> = File(root(), path).readLines()

private fun camel(snake: String): String {
    val words = snake.split("_")
    return words[0] + words.drop(1).joinToString("") { it.replaceFirstChar(Char::uppercaseChar) }
}

private fun wrappers(): List<Method> =
    Class.forName(WRAPPER).methods.filter { !it.isSynthetic && it.declaringClass.name == WRAPPER }

private fun fail(message: String): Nothing = throw IllegalStateException(message)

/** Every function of the C headers has a call in the wrapper or a line in the file of reasons. */
private fun coverage() {
    val header = lines("capi/include/ricemath_pressure.h").joinToString("\n")
    val names = Regex("^int32_t rm_pressure_(\\w+)\\(", RegexOption.MULTILINE)
        .findAll(header).map { it.groupValues[1] }.toList()
    if (names.isEmpty()) fail("no function found in the header")
    val reasons = lines("kotlin/not-in-this-package.tsv").filter { it.isNotBlank() }
        .associate { it.substringBefore('\t') to it.substringAfter('\t') }
    val source = File(root(), "kotlin/src/main/kotlin/com/ricemath/pressure/kotlin/Pressure.kt").readText()
    val missing = mutableListOf<String>()
    var wrapped = 0
    for (name in names) {
        val base = name.removeSuffix("_propagate").removeSuffix("_u")
        val call = "Pressure.${camel(base)}("
        val form = if (base == name) "settings: Settings?" else "correlation: Array<DoubleArray>?"
        val has = if (name.endsWith("_batch")) {
            wrappers().any {
                it.name == camel(name) && it.returnType == Void.TYPE &&
                    it.parameterTypes.isNotEmpty() && it.parameterTypes.all { t -> t == DoubleArray::class.java }
            }
        } else {
            source.contains(call) && source.lines().any {
                it.startsWith("fun ${camel(base)}(") && it.contains(form)
            }
        }
        if (has) wrapped++ else if (!reasons.containsKey("rm_pressure_$name")) missing += name
    }
    if (missing.isNotEmpty()) fail("no Kotlin call and no line in not-in-this-package.tsv: $missing")
    println("coverage: ${names.size} header names, $wrapped wrapped, ${reasons.size} with a reason")
}

private fun scale(values: List<Double>): Double = values.maxOf { Math.abs(it) }

private fun close(got: Double, want: Double, scale: Double): Boolean =
    Math.abs(got - want) <= 1e-9 * Math.abs(want) + 1e-12 * scale

private fun member(type: Class<*>, option: String): Any? {
    var contains: Any? = null
    for (c in type.enumConstants) {
        val n = c.toString().lowercase(Locale.ROOT)
        if (n == option) return c
        if (n.contains(option)) contains = c
    }
    return contains
}

private fun arguments(m: Method, values: List<Double>, options: List<String>, measured: Boolean): Array<Any?> {
    var v = 0
    var o = 0
    val args = arrayOfNulls<Any?>(m.parameterCount)
    for (i in 0 until m.parameterCount - 1) {
        val t = m.parameterTypes[i]
        args[i] = if (t.isEnum) member(t, options[o++]) else {
            val x = values[v++]
            if (measured) Measured(x, 0.0) else x
        }
    }
    return args
}

private fun field(result: Any, name: String): Double {
    if (result is Double) return result
    val v = result.javaClass.getMethod(camel(name)).invoke(result)
    return when (v) {
        is Number -> v.toDouble()
        is Boolean -> if (v) 1.0 else 0.0
        else -> Double.NaN
    }
}

private fun find(list: List<Method>, name: String, measured: Boolean): Method? = list.firstOrNull { m ->
    val kinds = m.parameterTypes.dropLast(1)
    m.name == name && kinds.isNotEmpty() && kinds.all {
        it.isEnum || (if (measured) it == Measured::class.java else it == Double::class.javaPrimitiveType)
    } && m.parameterTypes.last() == (if (measured) Array<DoubleArray>::class.java else Settings::class.java)
}

/** Replay of the data of the Java tests, with the tolerances of the Java test. */
private fun replay() {
    val list = wrappers()
    val seen = mutableSetOf<String>()
    val batches = mutableSetOf<String>()
    var rows = 0
    for (file in listOf("cylinder", "thickness", "external", "piping")) {
        val all = lines("tests/data/$file.tsv")
        for (line in all.drop(1)) {
            val c = line.split("\t")
            if (c.size < 6) continue
            val name = camel(c[0])
            val m = find(list, name, false) ?: fail("no wrapper for ${c[0]}")
            val options = if (c[2] == "-") emptyList() else c[2].split(":")
            val values = c[3].split(";").map { it.toDouble() }
            val want = c[5].toDouble()
            val got = field(m.invoke(null, *arguments(m, values, options, false)) ?: fail("null"), c[4])
            if (!close(got, want, scale(values))) fail("${c[0]} ${c[1]} ${c[4]}: got $got, expected $want")
            // Oracle rows verify that generated array calls forward every input and the caller's output.
            list.firstOrNull { it.name == name + "Batch" }?.let { batch ->
                val out = DoubleArray(1)
                val columns = values.map { doubleArrayOf(it) } + listOf(out)
                batch.invoke(null, *columns.toTypedArray())
                if (out.single().toBits() != got.toBits()) fail("${c[0]} batch differs from scalar bits")
                if (!close(out.single(), want, scale(values))) fail("${c[0]} batch differs from oracle")
                batch.invoke(null, *columns.map { DoubleArray(0) }.toTypedArray())
                batch.invoke(null, *(columns.dropLast(1) + listOf(columns.first())).toTypedArray())
                if (columns.first().single().toBits() != got.toBits()) fail("${c[0]} aliased batch differs")
                batches += batch.name
            }
            find(list, name, true)?.let { u ->
                val r = u.invoke(null, *arguments(u, values, options, true))!!
                val x = if (r is Uncertain) r else r.javaClass.getMethod(camel(c[4])).invoke(r)
                val value = (x as Uncertain).value
                if (!close(value, want, scale(values))) fail("${c[0]} ${c[1]} uncertain form: $value")
            }
            seen += name
            rows++
        }
    }
    if (rows < 100) fail("only $rows rows replayed")
    if (batches.size != 8) fail("expected eight batch replays, got ${batches.size}")
    for (m in list.filter { find(list, it.name, false) == it && it.name !in seen }) {
        println("no replay data for ${m.name}: no row in tests/data")
    }
    println("replay: $rows rows, double and uncertain forms, ${batches.size} batches; no float form in this package")
}

/** A wrong input throws PressureException with a kind, through the wrapper. */
private fun errors() {
    val cls = Class.forName(WRAPPER)
    val m = find(wrappers(), "lameHoopStress", false) ?: fail("no wrapper lameHoopStress")
    check(cls.name == WRAPPER)
    try {
        m.invoke(null, 50e6, 0.0, 0.05, 0.1, 0.5, null)
        fail("no error for r outside the cylinder")
    } catch (e: InvocationTargetException) {
        val cause = e.cause as? PressureException ?: throw e
        if (cause.kind() != "OutOfRange") fail("kind: ${cause.kind()}")
        if (cause.argument().isEmpty() || cause.reason().isEmpty()) fail("argument or reason is empty")
    }
    val u = find(wrappers(), "lameHoopStress", true) ?: fail("no uncertain wrapper")
    val bad = Measured(50e6, -1.0)
    val ok = Measured(0.05, 0.0)
    try {
        u.invoke(null, bad, Measured(0.0, 0.0), ok, Measured(0.1, 0.0), ok, null)
        fail("no error for a negative standard deviation")
    } catch (e: InvocationTargetException) {
        if ((e.cause as? PressureException)?.kind() != "BadStdDev") fail("kind: ${e.cause}")
    }
    println("errors: 2 checks")
}

/** The example of the page runs and gives the output of the page. */
private fun page() {
    val text = lines("kotlin/README.md").joinToString("\n")
    if (text.contains("<!-- package: in preparation -->")) fail("the page is in preparation")
    val source = lines("kotlin/examples/Example.kt").joinToString("\n")
    if (!text.contains("```kotlin\n$source\n```")) fail("the page does not hold examples/Example.kt")
    val old = System.out
    val buffer = ByteArrayOutputStream()
    System.setOut(PrintStream(buffer, true, "UTF-8"))
    try {
        Class.forName("ExampleKt").getMethod("main").invoke(null)
    } finally {
        System.setOut(old)
    }
    val output = buffer.toString("UTF-8").replace("\r", "")
    if (!text.contains("```text\n$output```")) fail("the page does not show this output:\n$output")
    println("page: example ran, ${output.lines().size - 1} output lines match")
}

fun main(args: Array<String>) {
    try {
        when (args.firstOrNull()) {
            "coverage" -> coverage()
            "replay" -> replay()
            "errors" -> errors()
            "page" -> page()
            else -> fail("name a test: coverage, replay, errors or page")
        }
    } catch (e: IllegalStateException) {
        println("FAIL: ${e.message}")
        throw e
    }
}
