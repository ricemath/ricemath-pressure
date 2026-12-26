package com.ricemath.pressure;

/**
 * A warning of an uncertain result.
 *
 * @param kind {@code near_limit} or {@code outside_calibration}
 * @param input the name of the input that caused the warning
 */
public record Warning(String kind, String input) {
}
