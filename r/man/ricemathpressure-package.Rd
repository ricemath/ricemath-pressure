\name{ricemathpressure-package}
\alias{ricemathpressure-package}
\alias{settings}
\alias{settings_from_file}
\alias{settings_from_env}
\alias{set_default_settings}
\alias{settings_yaml}
\alias{describe_settings}
\alias{settings_get}
\alias{settings_set}
\alias{settings_apply_yaml}
\alias{settings_apply_env_text}
\alias{settings_fingerprint}
\title{Settings of ricemathpressure}
\description{
A settings object holds the constants of the calculation. At load the package reads the file that
\env{RICEMATH_CONFIG} names, then the variables \env{RICEMATH_PRESSURE_*}; it reads no other file.
The text goes to the parser of the C library. A change gives a new object.
}
\usage{
settings(builtin = FALSE)
settings_from_file(path, base = settings(builtin = TRUE))
settings_from_env(environ = Sys.getenv(), base = settings(builtin = TRUE))
set_default_settings(s)
settings_yaml(s = settings())
describe_settings(s = settings())
settings_get(s, key)
settings_set(s, key, value = NULL, std_dev = NULL, fraction = NULL)
settings_apply_yaml(s, text)
settings_apply_env_text(s, text)
settings_fingerprint(s = settings())
}
\arguments{
\item{builtin}{\code{TRUE} gives the factory defaults.}
\item{path}{A \code{.yml} file.}
\item{base}{The settings that the text changes.}
\item{environ}{A named list or vector of environment variables.}
\item{s}{A settings object.}
\item{key}{A key such as \code{constants.speed_of_light}.}
\item{value}{A number, or the name of a set.}
\item{std_dev}{The standard deviation of the value.}
\item{fraction}{A pair \code{c(numerator, denominator)} for an exact number.}
\item{text}{Config text.}
}
\value{A settings object, text, or a data frame (\code{describe_settings}).}
