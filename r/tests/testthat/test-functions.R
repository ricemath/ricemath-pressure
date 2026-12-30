member <- function(option, names) {
  hit <- names[names == option]
  if (length(hit) == 0L) hit <- names[grepl(option, names, fixed = TRUE)]
  hit[[1L]]
}

enum_tables <- list(shape = ricemathpressure:::.rm_enum_shape, ends = ricemathpressure:::.rm_enum_ends,
                    edge = ricemathpressure:::.rm_enum_edge, criterion = ricemathpressure:::.rm_enum_criterion)

read_rows <- function() {
  files <- Sys.glob(file.path(repo_root(), "tests", "data", "*.tsv"))
  files <- files[basename(files) != "plain_api.tsv"] # the pins of tests/plain_api.rs have no oracle columns
  skip_if(length(files) == 0L, "tests/data not found")
  rows <- do.call(rbind, lapply(files, function(f) read.delim(f, colClasses = "character", quote = "", na.strings = character())))
  rows
}

# The arguments of one row: the numbers of `inputs` and the options in the order of the enum arguments.
row_args <- function(fname, row) {
  fn <- get(fname, envir = asNamespace("ricemathpressure"))
  formal <- setdiff(names(formals(fn)), c("std_dev", "correlation", "settings"))
  values <- as.numeric(strsplit(row$inputs, ";", fixed = TRUE)[[1L]])
  options <- if (row$option == "-") character() else strsplit(row$option, ":", fixed = TRUE)[[1L]]
  args <- list()
  vi <- 0L
  oi <- 0L
  for (n in formal) {
    if (n %in% names(enum_tables)) {
      oi <- oi + 1L
      args[[n]] <- member(options[[oi]], names(enum_tables[[n]]))
    } else {
      vi <- vi + 1L
      args[[n]] <- values[[vi]]
    }
  }
  args
}

test_that("every function replays its reference rows; vector calls give the bits of the scalar calls", {
  rows <- read_rows()
  # these two have no row in tests/data; the next tests call them
  expect_setequal(setdiff(ricemathpressure:::rm_function_names, rows$function.),
                  c("external_collapse", "largest_unsupported_length"))
  for (i in seq_len(nrow(rows))) {
    row <- rows[i, ]
    fn <- get(row$function., envir = asNamespace("ricemathpressure"))
    args <- row_args(row$function., row)
    got <- do.call(fn, args)
    if (is.list(got)) got <- got[[row$output]]
    want <- as.numeric(row$value)
    tag <- paste(row$function., row$case)
    expect_true(isTRUE(all.equal(got, want, tolerance = 1e-9)) || abs(got - want) <= 1e-12 * max(abs(unlist(args[vapply(args, is.numeric, NA)]))),
                info = tag)
    # the same call as the first row of a vector of two: the bits are those of the C call
    doubled <- lapply(args, function(a) if (is.numeric(a)) c(a, a) else a)
    both <- do.call(fn, doubled)
    if (is.list(both)) both <- both[[row$output]]
    expect_identical(both, c(got, got), info = tag)
  }
})

test_that("each function gives a condition of class ricemath_pressure_error for an invalid input", {
  rows <- read_rows()
  for (fname in ricemathpressure:::rm_function_names) {
    fn <- get(fname, envir = asNamespace("ricemathpressure"))
    if (fname %in% rows$function.) {
      args <- row_args(fname, rows[rows$function. == fname, ][1L, ])
      args[[names(args)[vapply(args, is.numeric, NA)][[1L]]]] <- NaN
    } else { # no reference row: each number is NaN
      formal <- setdiff(names(formals(fn)), c("std_dev", "correlation", "settings"))
      args <- stats::setNames(rep(list(NaN), length(formal)), formal)
    }
    err <- tryCatch(do.call(fn, args), ricemath_pressure_error = function(e) e)
    expect_s3_class(err, "ricemath_pressure_error")
    expect_true(nzchar(err$kind) && is.character(err$argument) && is.character(err$reason), info = fname)
    expect_identical(err$row, 1L, info = fname)
  }
})

test_that("std_dev gives an uncertain result, and a wrong one gives an error", {
  s <- cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85, std_dev = list(p = 1e4, r = 0.001))
  expect_s3_class(s, "ricemath_pressure_uncertain")
  expect_identical(s$value, cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85))
  expect_gt(s$std_dev, 0)
  expect_identical(nrow(as.data.frame(s)), 1L)
  expect_equal(cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85, std_dev = list(p = 0))$std_dev, 0)
  m <- thin_wall_membrane_stresses(c(1e6, 2e6), 0.5, 0.01, "cylinder", "closed", std_dev = c(p = 1e4))
  expect_named(m, c("hoop", "axial", "radial"))
  expect_length(m$hoop$value, 2L)
  err <- tryCatch(cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85, std_dev = c(p = -1)), ricemath_pressure_error = function(e) e)
  expect_identical(err$kind, "BadStdDev")
  err <- tryCatch(cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85, std_dev = c(x = 1)), ricemath_pressure_error = function(e) e)
  expect_identical(err$kind, "BadStdDev")
  err <- tryCatch(external_collapse(2e11, 0.3, 0.01, 1, 1, std_dev = c(t = 1e-4)), ricemath_pressure_error = function(e) e)
  expect_identical(err$kind, "Unavailable")
})

test_that("an argument of the wrong length or the wrong option gives an error", {
  err <- tryCatch(cylinder_thickness_hoop(c(1, 2, 3), c(1, 2), 1, 1), ricemath_pressure_error = function(e) e)
  expect_identical(err$kind, "LengthMismatch")
  err <- tryCatch(thin_wall_membrane_stresses(1e6, 0.5, 0.01, "cube", "closed"), ricemath_pressure_error = function(e) e)
  expect_identical(err$kind, "OutOfRange")
  expect_identical(err$argument, "shape")
  expect_length(cylinder_thickness_hoop(numeric(), 1, 1, 1), 0L)
  err <- tryCatch(cylinder_thickness_hoop(2e6, 0.5, 138e6, 0.85, settings = 1), ricemath_pressure_error = function(e) e)
  expect_identical(err$kind, "BadSetting")
})
