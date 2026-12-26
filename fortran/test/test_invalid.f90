! One invalid input (NaN) for each function, in the plain form and in the `_u` form.
program test_invalid
  use gen_dispatch, only: invalid_input_all, function_names
  use test_common, only: failures_report
  implicit none
  integer :: failures
  character(len=2000) :: failed
  call invalid_input_all(failures, failed)
  if (failures > 0) print '(a)', 'failed:' // trim(failed)
  call failures_report('invalid input', failures, size(function_names()))
end program test_invalid
