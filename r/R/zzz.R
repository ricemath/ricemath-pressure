# At load: the file of RICEMATH_CONFIG, then the variables RICEMATH_PRESSURE_*. No other file is read.
.onLoad <- function(libname, pkgname) {
  .Call(C_rm_set_signal, .rm_signal)
  s <- settings(builtin = TRUE)
  path <- Sys.getenv("RICEMATH_CONFIG", "")
  if (nzchar(path)) s <- settings_from_file(path, s)
  s <- settings_from_env(Sys.getenv(), s)
  .rm_state$default <- s
}
