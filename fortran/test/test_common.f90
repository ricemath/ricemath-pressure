! Helpers of the tests: text split, file read, number read, report.
module test_common
  use, intrinsic :: iso_c_binding, only: c_double
  implicit none
  private
  public :: split, read_lines, to_real, failures_report, close_to
contains
  ! Splits `text` at `sep` into `parts`; `n` is the number of parts found (at most size(parts) are kept).
  subroutine split(text, sep, parts, n)
    character(len=*), intent(in) :: text
    character(len=1), intent(in) :: sep
    character(len=*), intent(out) :: parts(:)
    integer, intent(out) :: n
    integer :: i, start
    n = 0
    parts = ''
    start = 1
    do i = 1, len(text) + 1
      if (i > len(text)) then
        n = n + 1
        if (n <= size(parts)) parts(n) = text(start:len(text))
      else if (text(i:i) == sep) then
        n = n + 1
        if (n <= size(parts)) parts(n) = text(start:i - 1)
        start = i + 1
      end if
    end do
  end subroutine split

  ! Reads all lines of a text file into `lines`.
  subroutine read_lines(path, lines, count)
    character(len=*), intent(in) :: path
    character(len=*), allocatable, intent(out) :: lines(:)
    integer, intent(out) :: count
    integer :: unit, ios, n
    character(len=4096) :: line
    count = 0
    open (newunit=unit, file=path, status='old', action='read', iostat=ios)
    if (ios /= 0) then
      allocate (lines(0))
      return
    end if
    n = 0
    do
      read (unit, '(a)', iostat=ios) line
      if (ios /= 0) exit
      n = n + 1
    end do
    rewind (unit)
    allocate (lines(n))
    do count = 1, n
      read (unit, '(a)') line
      lines(count) = trim(line)
    end do
    count = n
    close (unit)
  end subroutine read_lines

  function to_real(text) result(x)
    character(len=*), intent(in) :: text
    real(c_double) :: x
    integer :: ios
    read (text, *, iostat=ios) x
    if (ios /= 0) x = huge(x)
  end function to_real

  function close_to(a, b, rel, floor) result(ok)
    real(c_double), intent(in) :: a, b, rel
    real(c_double), intent(in), optional :: floor
    logical :: ok
    ok = abs(a - b) <= rel * max(abs(a), abs(b)) + 1.0e-300_c_double
    if (present(floor)) ok = ok .or. abs(a - b) <= floor
  end function close_to

  subroutine failures_report(name, failures, checks)
    character(len=*), intent(in) :: name
    integer, intent(in) :: failures, checks
    print '(a, ": ", i0, " checks, ", i0, " failures")', name, checks, failures
    if (failures > 0) error stop 1
    if (checks == 0) error stop 'no check was run'
  end subroutine failures_report
end module test_common
