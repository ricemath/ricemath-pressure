package com.ricemath.pressure;

/**
 * A number with its standard deviation.
 *
 * @param value the number
 * @param stdDev the standard deviation, 0 or more
 */
public record Measured(double value, double stdDev) {
    /**
     * A number that has no uncertainty.
     *
     * @param value the number
     * @return the number with standard deviation 0
     */
    public static Measured exact(double value) {
        return new Measured(value, 0.0);
    }
}
