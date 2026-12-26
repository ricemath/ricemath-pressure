! Coverage: each function of the C header has a binding in src/ricemath_pressure.f90, and each function
! that has a `_u` or `_propagate` form in the header has it there too. The header is read here; no count is typed.
program test_coverage
  use test_common, only: read_lines, failures_report
  implicit none
  character(len=*), parameter :: header = '../capi/include/ricemath_pressure.h'
  character(len=*), parameter :: source = 'src/ricemath_pressure.f90'
  character(len=4096), allocatable :: hl(:), sl(:)
  character(len=:), allocatable :: all_source
  integer :: nh, ns, i, p, q, found_names, failures, checks
  character(len=200) :: name
  call read_lines(header, hl, nh)
  call read_lines(source, sl, ns)
  if (nh == 0 .or. ns == 0) error stop 'cannot read the header or the module'
  all_source = ''
  do i = 1, ns
    all_source = all_source // trim(sl(i)) // char(10)
  end do
  failures = 0
  checks = 0
  found_names = 0
  do i = 1, nh
    p = index(hl(i), 'int32_t rm_pressure_')
    if (p /= 1) cycle
    q = index(hl(i), '(')
    name = hl(i)(len('int32_t ') + 1:q - 1)
    found_names = found_names + 1
    checks = checks + 1
    if (index(all_source, 'bind(C, name="' // trim(name) // '")') == 0) then
      failures = failures + 1
      print '(a)', 'no binding for ' // trim(name)
    end if
    ! the Fortran name of the wrapper
    checks = checks + 1
    if (.not. has_wrapper(all_source, trim(name(len('rm_pressure_') + 1:)))) then
      failures = failures + 1
      print '(a)', 'no Fortran procedure for ' // trim(name)
    end if
  end do
  if (found_names == 0) error stop 'no function found in the header'
  call failures_report('coverage of the C header', failures, checks)
contains
  ! A C function `x` is `x_real` or `x_u` or `x_propagate` or `x_batch` or a settings procedure.
  function has_wrapper(text, cname) result(ok)
    character(len=*), intent(in) :: text, cname
    logical :: ok
    character(len=:), allocatable :: f
    f = cname
    if (len(f) > 6) then
      if (f(1:9) == 'settings_') then
        ok = index(text, 'subroutine ' // f // '(') > 0 .or. index(text, 'subroutine ' // f // ' ') > 0 &
             .or. index(text, 'function ' // f // '(') > 0 .or. index(text, 'subroutine ' // 'settings_') > 0
        return
      end if
    end if
    if (len(f) > 2 .and. f(len(f) - 1:) == '_u') then
      ok = index(text, 'subroutine ' // f // '(') > 0
    else if (len(f) > 10 .and. f(len(f) - 9:) == '_propagate') then
      ok = index(text, 'subroutine ' // f // '(') > 0
    else if (len(f) > 6 .and. f(len(f) - 5:) == '_batch') then
      ok = index(text, 'subroutine ' // f // '(') > 0
    else
      ok = index(text, 'subroutine ' // f // '_real(') > 0
    end if
  end function has_wrapper
end program test_coverage
