package com.ricemath.pressure;

import java.util.Map;

/** The error of a call. It has the kind, the name of the argument and the reason. */
public final class PressureException extends IllegalArgumentException {
    private static final long serialVersionUID = 1L;
    private static final Map<Integer, String> KINDS = Map.ofEntries(
        Map.entry(1, "OutOfRange"), Map.entry(2, "NotFinite"), Map.entry(3, "BadSetting"),
        Map.entry(10, "BadStdDev"), Map.entry(11, "BadCorrelation"), Map.entry(12, "Unavailable"),
        Map.entry(13, "LengthMismatch"), Map.entry(20, "UnknownKey"), Map.entry(21, "UnknownSet"),
        Map.entry(22, "BadNumber"), Map.entry(23, "OutOfRange"), Map.entry(24, "NegativeStdDev"),
        Map.entry(25, "BadSyntax"), Map.entry(26, "TooDeep"), Map.entry(27, "DuplicateKey"),
        Map.entry(28, "DuplicateSection"), Map.entry(29, "NotSupported"), Map.entry(100, "NullPointer"),
        Map.entry(101, "Internal"), Map.entry(102, "BufferTooSmall"));

    /** The kind. */
    private final String kind;
    /** The argument. */
    private final String argument;
    /** The reason. */
    private final String reason;
    /** The line. */
    private final int line;

    /** The first invalid batch element, or -1. */
    private final int elementIndex;

    /**
     * Makes an error.
     *
     * @param kind the kind, for example {@code OutOfRange}
     * @param argument the name of the argument or setting, or an empty text
     * @param reason the reason, or an empty text
     * @param line the line of a config text, or 0
     */
    public PressureException(String kind, String argument, String reason, int line) {
        this(kind, argument, reason, line, -1);
    }

    private PressureException(String kind, String argument, String reason, int line, int elementIndex) {
        super(kind + (argument.isEmpty() ? "" : " (" + argument + ")") + (reason.isEmpty() ? "" : ": " + reason)
            + (line > 0 ? " at line " + line : ""));
        this.kind = kind;
        this.argument = argument;
        this.reason = reason;
        this.line = line;
        this.elementIndex = elementIndex;
    }

    /**
     * Makes the error for a status code of the C library.
     *
     * @param status the status code
     * @param argument the name of the argument or setting
     * @param reason the reason
     * @param line the line of a config text, or 0
     * @return the error
     */
    public static PressureException fromStatus(int status, String argument, String reason, int line) {
        return new PressureException(KINDS.getOrDefault(status, "Status" + status), argument, reason, line);
    }

    static PressureException batchStatus(int status, String argument, String reason, int index) {
        return new PressureException(KINDS.getOrDefault(status, "Status" + status), argument, reason, 0, index);
    }

    /** The first invalid element of a batch, or -1 for other errors.
     * @return the zero-based element index, or -1
     */
    public int elementIndex() {
        return elementIndex;
    }

    /**
     * The value.
     *
     * @return the kind, for example {@code OutOfRange} or {@code BadCorrelation}
     */
    public String kind() {
        return kind;
    }

    /**
     * The value.
     *
     * @return the name of the argument or setting, or an empty text
     */
    public String argument() {
        return argument;
    }

    /**
     * The value.
     *
     * @return the reason, or an empty text
     */
    public String reason() {
        return reason;
    }

    /**
     * The value.
     *
     * @return the line of a config text, or 0
     */
    public int line() {
        return line;
    }
}
