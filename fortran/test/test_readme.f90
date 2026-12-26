! The example of fortran/README.md: its output is the text in the README.
program test_readme
  use, intrinsic :: iso_c_binding, only: c_double
  use ricemath_pressure
  use test_common, only: read_lines, failures_report
  implicit none
  real(c_double) :: t
  type(measured) :: p, d, s
  type(uncertain) :: u
  character(len=40) :: line1, line2
  character(len=4096), allocatable :: lines(:)
  integer :: n, i, failures, checks
  logical :: f1, f2
  call pipe_pressure_thickness(1.0e6_c_double, 0.1_c_double, 1.0e8_c_double, t)
  write (line1, '(es12.5)') t
  p = measured(1.0e6_c_double, 1.0e4_c_double)
  d = measured(0.1_c_double, 0.0_c_double)
  s = measured(1.0e8_c_double, 5.0e6_c_double)
  call pipe_pressure_thickness(p, d, s, u)
  write (line2, '(2es12.5)') u%value, u%std_dev
  call read_lines('README.md', lines, n)
  f1 = .false.
  f2 = .false.
  do i = 1, n
    if (trim(lines(i)) == trim(line1)) f1 = .true.
    if (trim(lines(i)) == trim(line2)) f2 = .true.
  end do
  failures = 0
  checks = 2
  if (.not. f1) failures = failures + 1
  if (.not. f2) failures = failures + 1
  call failures_report('README example', failures, checks)
end program test_readme
