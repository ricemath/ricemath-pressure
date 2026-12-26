# Errors: a condition of class `ricemath_pressure_error` with the fields kind, argument and reason.

.rm_kinds <- c(`1` = "OutOfRange", `2` = "NotFinite", `3` = "BadSetting", `10` = "BadStdDev",
               `11` = "BadCorrelation", `12` = "Unavailable", `13` = "LengthMismatch",
               `20` = "UnknownKey", `21` = "UnknownSet", `22` = "BadNumber", `23` = "OutOfRange",
               `24` = "NegativeStdDev", `25` = "BadSyntax", `26` = "TooDeep", `27` = "DuplicateKey",
               `28` = "DuplicateSection", `29` = "NotSupported", `100` = "NullPointer",
               `101` = "Internal", `102` = "BufferTooSmall")

.rm_condition <- function(kind, argument, reason, line = 0L, row = 0L, config = FALSE) {
  text <- kind
  if (nzchar(argument)) text <- paste0(text, " (", argument, ")")
  if (nzchar(reason)) text <- paste0(text, ": ", reason)
  if (line > 0L) text <- paste0("line ", line, ": ", text)
  if (row > 0L) text <- paste0("row ", row, ": ", text)
  structure(class = c(if (config) "ricemath_pressure_config_error", "ricemath_pressure_error", "error", "condition"),
            list(message = text, call = NULL, kind = kind, argument = argument, reason = reason,
                 line = as.integer(line), row = as.integer(row)))
}

# Called from the C glue for a non-zero status of the C library.
.rm_signal <- function(code, argument, reason, line, row) {
  kind <- .rm_kinds[[as.character(code)]]
  if (is.null(kind)) kind <- paste0("Status", code)
  stop(.rm_condition(kind, argument, reason, line, row, config = code >= 20L && code <= 29L))
}

.rm_fail <- function(kind, argument, reason) stop(.rm_condition(kind, argument, reason))
