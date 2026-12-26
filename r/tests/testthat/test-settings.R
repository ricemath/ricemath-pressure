unescape <- function(text) gsub("\\\\t", "\t", gsub("\\\\r", "\r", gsub("\\\\n", "\n", text)))

read_cases <- function() {
  path <- file.path(repo_root(), "spec", "config_cases.tsv")
  skip_if_not(file.exists(path), "spec/config_cases.tsv not found")
  lines <- readLines(path, encoding = "UTF-8")
  lines <- lines[nzchar(trimws(lines)) & !startsWith(lines, "#")]
  strsplit(lines, "\t", fixed = TRUE)
}

test_that("each case of spec/config_cases.tsv gives its result", {
  cases <- read_cases()
  expect_gte(length(cases), 33L)
  for (case in cases) {
    id <- case[[1L]]
    form <- case[[2L]]
    body <- unescape(case[[3L]])
    words <- strsplit(case[[4L]], " ")[[1L]]
    base <- settings(builtin = TRUE)
    run <- function() if (form == "yaml") settings_apply_yaml(base, body) else settings_apply_env_text(base, body)
    checks <- if (length(case) >= 5L) Filter(nzchar, strsplit(case[[5L]], ";")[[1L]]) else character()
    if (words[[1L]] == "ok") {
      s <- run()
      expect_identical(attr(s, "applied"), as.integer(words[[2L]]), info = id)
    } else {
      err <- tryCatch(run(), ricemath_pressure_error = function(e) e)
      expect_s3_class(err, "ricemath_pressure_error")
      expect_identical(err$kind, words[[2L]], info = id)
      expect_identical(err$line, as.integer(words[[3L]]), info = id)
      expect_true(is.character(err$argument) && is.character(err$reason), info = id)
      s <- base # after an error the settings are not changed
    }
    for (item in checks) {
      kv <- strsplit(item, "=", fixed = TRUE)[[1L]]
      want <- as.numeric(strsplit(kv[[2L]], " ")[[1L]])
      expect_equal(unname(settings_get(s, kv[[1L]])), want, tolerance = 0, info = paste(id, kv[[1L]]))
    }
  }
})

test_that("settings values, fractions, copies, yaml round trip and fingerprint", {
  s <- settings(builtin = TRUE)
  t <- settings_set(s, "constants.speed_of_light", 3e8, std_dev = 10)
  expect_equal(unname(settings_get(t, "constants.speed_of_light")), c(3e8, 10))
  expect_equal(unname(settings_get(s, "constants.speed_of_light"))[[1L]], 299792458) # s is not changed
  f <- settings_set(s, "constants.gravitational_constant", fraction = c(1, 3))
  expect_identical(unname(settings_get(f, "constants.gravitational_constant"))[[1L]], 1 / 3)
  again <- settings_apply_yaml(settings(builtin = TRUE), settings_yaml(t))
  expect_identical(settings_yaml(again), settings_yaml(t))
  expect_identical(settings_fingerprint(settings(builtin = TRUE)), settings_fingerprint(settings(builtin = TRUE)))
  expect_false(identical(settings_fingerprint(s), settings_fingerprint(t)))
  err <- tryCatch(settings_set(s, "constants.gravity", 1), ricemath_pressure_error = function(e) e)
  expect_identical(err$kind, "UnknownKey")
  expect_identical(err$argument, "constants.gravity")
})

test_that("a file and the environment give settings; the order is file, then environment", {
  dir <- tempfile("rmp")
  dir.create(dir)
  path <- file.path(dir, "config.yml")
  writeLines(c("pressure:", "  constants.speed_of_light: 3e8"), path)
  s <- settings_from_file(path)
  expect_equal(unname(settings_get(s, "constants.speed_of_light"))[[1L]], 3e8)
  d <- describe_settings(s)
  expect_identical(d$source[d$key == "constants.speed_of_light"], paste("file", path))
  expect_identical(d$source[d$key == "constants.planck_constant"], "default")
  e <- settings_from_env(c(RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT = "2e8", OTHER = "1"), base = s)
  expect_equal(unname(settings_get(e, "constants.speed_of_light"))[[1L]], 2e8)
  expect_identical(attr(e, "applied"), 1L)
  expect_identical(settings_yaml(settings_from_env(character())), settings_yaml(settings(builtin = TRUE)))
})

test_that("set_default_settings changes settings() and describe_settings lists each key", {
  old <- settings()
  on.exit(set_default_settings(old))
  set_default_settings(settings_set(settings(builtin = TRUE), "constants.speed_of_light", 3e8))
  expect_equal(unname(settings_get(settings(), "constants.speed_of_light"))[[1L]], 3e8)
  d <- describe_settings()
  expect_equal(nrow(d), 6L)
  expect_true(all(nzchar(d$unit)) && all(nzchar(d$citation)))
})

test_that("the package reads RICEMATH_CONFIG and RICEMATH_PRESSURE_* when it is loaded", {
  skip_if_not(nzchar(Sys.getenv("RM_R_LIB", "")), "no library path from the gate")
  dir <- tempfile("rmp")
  dir.create(dir)
  path <- file.path(dir, "config.yml")
  writeLines(c("pressure:", "  constants.speed_of_light: 3e8", "  constants.planck_constant: 7e-34"), path)
  code <- paste0(".libPaths(c('", Sys.getenv("RM_R_LIB"), "', .libPaths()));",
                 "suppressMessages(library(ricemathpressure));",
                 "cat(settings_get(settings(), 'constants.speed_of_light')[['value']], settings_get(settings(), 'constants.planck_constant')[['value']])")
  out <- system2(file.path(R.home("bin"), "Rscript"), c("-e", shQuote(code)), stdout = TRUE,
                 env = c(paste0("RICEMATH_CONFIG=", path), "RICEMATH_PRESSURE_CONSTANTS__PLANCK_CONSTANT=8e-34"))
  expect_identical(out, "3e+08 8e-34")
})
