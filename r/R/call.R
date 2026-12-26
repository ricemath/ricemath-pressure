# Call helpers for the functions of functions.R. No formula is here.

.rm_enum <- function(table, value, argument) {
  if (is.character(value)) {
    key <- gsub("[- ]", "_", tolower(value))
    hit <- match(key, names(table))
    if (anyNA(hit)) .rm_fail("OutOfRange", argument, paste0("not one of: ", paste(names(table), collapse = ", ")))
    return(unname(table[hit]))
  }
  if (is.numeric(value) && all(value %in% table)) return(as.integer(value))
  .rm_fail("OutOfRange", argument, paste0("not one of: ", paste(names(table), collapse = ", ")))
}

.rm_std_dev <- function(std_dev, nums) {
  if (is.null(std_dev)) return(NULL)
  if (!is.list(std_dev)) std_dev <- as.list(std_dev)
  if (length(std_dev) > 0L && (is.null(names(std_dev)) || any(!nzchar(names(std_dev))))) {
    .rm_fail("BadStdDev", "std_dev", "give a named list or vector: one name for each uncertain argument")
  }
  unknown <- setdiff(names(std_dev), names(nums))
  if (length(unknown) > 0L) .rm_fail("BadStdDev", unknown[[1L]], "not a number argument of this function")
  sds <- lapply(names(nums), function(n) {
    v <- if (is.null(std_dev[[n]])) 0 else std_dev[[n]]
    if (!is.numeric(v) || anyNA(v)) .rm_fail("BadStdDev", n, "must be numbers")
    as.double(v)
  })
  names(sds) <- names(nums)
  sds
}

.rm_call <- function(name, nums, ints, std_dev, correlation, settings) {
  if (!is.null(settings) && !inherits(settings, "ricemath_pressure_settings")) {
    .rm_fail("BadSetting", "settings", "must be NULL or a settings object")
  }
  for (n in names(nums)) {
    if (!is.numeric(nums[[n]])) .rm_fail("NotFinite", n, "must be a numeric vector")
    nums[[n]] <- as.double(nums[[n]])
  }
  sds <- .rm_std_dev(std_dev, nums)
  if (!is.null(correlation)) {
    if (is.null(sds)) .rm_fail("BadCorrelation", "correlation", "no std_dev given")
    correlation <- as.double(t(as.matrix(correlation)))
  }
  raw <- .Call(C_rm_call, name, unname(nums), unname(ints), if (is.null(sds)) NULL else unname(sds), correlation)
  outputs <- attr(raw, "outputs")
  if (is.null(sds)) {
    attributes(raw) <- list(names = names(raw))
    if (isTRUE(attr(raw, "scalar"))) return(raw[[1L]])
    return(raw)
  }
  one <- function(j) structure(list(value = raw[[3L * j - 2L]], std_dev = raw[[3L * j - 1L]], warning = raw[[3L * j]]),
                               class = "ricemath_pressure_uncertain")
  if (isTRUE(attr(raw, "scalar"))) return(one(1L))
  stats::setNames(lapply(seq_along(outputs), one), outputs)
}

as.data.frame.ricemath_pressure_uncertain <- function(x, ...) {
  data.frame(value = x$value, std_dev = x$std_dev, warning = x$warning, stringsAsFactors = FALSE)
}
