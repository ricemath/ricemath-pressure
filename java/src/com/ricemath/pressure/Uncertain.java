package com.ricemath.pressure;

/**
 * An uncertain result.
 *
 * @param value the result
 * @param stdDev the standard deviation of the result
 * @param warning a warning, or null
 */
public record Uncertain(double value, double stdDev, Warning warning) {
}
