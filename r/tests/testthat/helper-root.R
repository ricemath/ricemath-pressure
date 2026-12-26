# The repository folder: the gate sets RM_R_REPO_ROOT; else three folders up from tests/testthat.
repo_root <- function() {
  root <- Sys.getenv("RM_R_REPO_ROOT", "")
  if (!nzchar(root)) root <- normalizePath(file.path(testthat::test_path(), "..", "..", ".."), mustWork = FALSE)
  root
}
