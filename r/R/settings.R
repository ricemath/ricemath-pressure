# Settings. R opens files and reads the environment; the text goes to the parser of the C library.
# A settings object is a value: each change gives a new object.

.rm_env_prefix <- "RICEMATH_PRESSURE_"
.rm_state <- new.env(parent = emptyenv())
.rm_keys <- unique(.rm_describe_data$key)
.rm_groups <- unique(sub("\\..*$", "", .rm_keys))

.rm_wrap <- function(block, origin = NULL, sets = NULL) {
  if (is.null(origin)) origin <- stats::setNames(rep("default", length(.rm_keys)), .rm_keys)
  if (is.null(sets)) sets <- stats::setNames(rep("codata2022", length(.rm_keys)), .rm_keys)
  structure(list(block = block, origin = origin, sets = sets), class = "ricemath_pressure_settings")
}

.rm_check <- function(s) {
  if (!inherits(s, "ricemath_pressure_settings")) .rm_fail("BadSetting", "settings", "must be a settings object")
  s
}

.rm_values <- function(s) vapply(.rm_keys, function(k) paste(.Call(C_rm_settings_get, s$block, k), collapse = " "), "")

# Marks the keys that a change moved from the old to the new block.
.rm_changed <- function(old, block, label) {
  new <- .rm_wrap(block, old$origin, old$sets)
  moved <- .rm_values(new) != .rm_values(old)
  new$origin[moved] <- label
  new
}

#' The default settings: the file of `RICEMATH_CONFIG` and the variables `RICEMATH_PRESSURE_*` that were read
#' when the package was loaded, or the factory defaults with `builtin = TRUE`.
settings <- function(builtin = FALSE) {
  if (builtin || is.null(.rm_state$default)) .rm_wrap(.Call(C_rm_settings_new)) else .rm_state$default
}

set_default_settings <- function(s) {
  .rm_state$default <- .rm_check(s)
  invisible(s)
}

settings_apply_yaml <- function(s, text) {
  .rm_check(s)
  r <- .Call(C_rm_settings_apply, s$block, 0L, paste(text, collapse = "\n"))
  out <- .rm_changed(s, r[[1L]], "yaml text")
  attr(out, "applied") <- r[[2L]]
  out
}

settings_apply_env_text <- function(s, text) {
  .rm_check(s)
  r <- .Call(C_rm_settings_apply, s$block, 1L, paste(text, collapse = "\n"))
  out <- .rm_changed(s, r[[1L]], "env text")
  attr(out, "applied") <- r[[2L]]
  out
}

.rm_read <- function(path) {
  size <- file.info(path)$size
  if (is.na(size)) .rm_fail("BadSyntax", path, "cannot read the file")
  rawToChar(readBin(path, "raw", size))
}

settings_from_file <- function(path, base = settings(builtin = TRUE)) {
  s <- .rm_check(base)
  r <- .Call(C_rm_settings_apply, s$block, 0L, .rm_read(path))
  out <- .rm_changed(s, r[[1L]], paste("file", path))
  attr(out, "applied") <- r[[2L]]
  out
}

settings_from_env <- function(environ = Sys.getenv(), base = settings(builtin = TRUE)) {
  s <- .rm_check(base)
  environ <- as.list(environ)
  applied <- 0L
  for (name in sort(grep(paste0("^", .rm_env_prefix), names(environ), value = TRUE))) {
    r <- .Call(C_rm_settings_apply_env_var, s$block, name, as.character(environ[[name]]))
    if (r[[2L]] != 0L) {
      s <- .rm_changed(s, r[[1L]], paste("environment variable", name))
      applied <- applied + 1L
    }
  }
  attr(s, "applied") <- applied
  s
}

settings_get <- function(s, key) {
  v <- .Call(C_rm_settings_get, .rm_check(s)$block, key)
  c(value = v[[1L]], std_dev = v[[2L]])
}

# value: a number, or a name (a set), or numerator/denominator through `fraction = c(num, den)`.
settings_set <- function(s, key, value, std_dev = NULL, fraction = NULL) {
  .rm_check(s)
  block <- s$block
  if (!is.null(fraction)) {
    block <- .Call(C_rm_settings_set_fraction, block, key, fraction[[1L]], fraction[[2L]])
    if (!is.null(std_dev)) block <- .Call(C_rm_settings_set, block, paste0(key, "_sd"), as.double(std_dev), 0)
  } else if (is.character(value)) {
    block <- .Call(C_rm_settings_set_named, block, key, value)
  } else {
    block <- .Call(C_rm_settings_set, block, key, as.double(value), if (is.null(std_dev)) 0 else as.double(std_dev))
  }
  out <- .rm_changed(s, block, "program")
  if (is.character(value) && key %in% .rm_groups) out$sets[startsWith(.rm_keys, paste0(key, "."))] <- value
  out
}

settings_yaml <- function(s = settings()) .Call(C_rm_settings_yaml, .rm_check(s)$block)

settings_fingerprint <- function(s = settings()) .Call(C_rm_settings_fingerprint, .rm_check(s)$block)

# For each key: value, standard deviation, unit, citation and the source of the value.
describe_settings <- function(s = settings()) {
  .rm_check(s)
  rows <- lapply(.rm_keys, function(k) {
    m <- .Call(C_rm_settings_get, s$block, k)
    set <- s$sets[[k]]
    hit <- .rm_describe_data[.rm_describe_data$set == set & .rm_describe_data$key == k, ]
    if (nrow(hit) == 0L) hit <- .rm_describe_data[.rm_describe_data$key == k, ][1L, ]
    cite <- if (s$origin[[k]] == "default" || set != "codata2022") hit$citation else "none: the value was set directly"
    data.frame(key = k, value = m[[1L]], std_dev = m[[2L]], unit = hit$unit, citation = cite,
               source = s$origin[[k]], stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

format.ricemath_pressure_settings <- function(x, ...) settings_yaml(x)

print.ricemath_pressure_settings <- function(x, ...) {
  cat("<ricemath_pressure_settings ", settings_fingerprint(x), ">\n", sep = "")
  invisible(x)
}
