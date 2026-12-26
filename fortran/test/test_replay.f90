! Replays the reference rows of tests/data/*.tsv (the data of the other languages) through the plain form,
! the `_u` form and the `_propagate` form.
program test_replay
  use, intrinsic :: iso_c_binding, only: c_double
  use gen_dispatch, only: call_plain, call_u, call_propagate
  use test_common, only: split, read_lines, to_real, failures_report, close_to
  implicit none
  character(len=*), parameter :: files(4) = [character(len=10) :: 'cylinder', 'thickness', 'external', 'piping']
  integer :: f, i, k, n, nlines, failures, checks, nin, nlab, st, ng
  character(len=4096), allocatable :: lines(:)
  character(len=700) :: cols(8), ins(40), labs(4), grads(40)
  real(c_double) :: inputs(40), got, expected, v, sd, grad(40), g0(40)
  logical :: found
  failures = 0
  checks = 0
  do f = 1, size(files)
    call read_lines('../tests/data/' // trim(files(f)) // '.tsv', lines, nlines)
    do i = 2, nlines
      call split(lines(i), char(9), cols, n)
      if (n < 7) cycle
      if (trim(cols(3)) == '-') then
        nlab = 0
        labs = ''
      else
        call split(trim(cols(3)), ':', labs, nlab)
      end if
      call split(trim(cols(4)), ';', ins, nin)
      do k = 1, nin
        inputs(k) = to_real(ins(k))
      end do
      expected = to_real(cols(6))
      call call_plain(trim(cols(1)), inputs(1:nin), labs(1:max(nlab, 1)), trim(cols(5)), got, st, found)
      checks = checks + 1
      if (.not. found .or. st /= 0 .or. .not. close_to(got, expected, 1.0e-12_c_double, floor_of(expected, inputs(1:nin)))) then
        failures = failures + 1
        print '(a, 1x, a, 1x, a, 1x, 3es24.16)', 'plain', trim(cols(1)), trim(cols(2)), got, expected, real(st)
      end if
      ! the `_u` form: same value; a standard deviation of 0 gives 0, one of 1 % gives a number >= 0
      call call_u(trim(cols(1)), inputs(1:nin), labs(1:max(nlab, 1)), 0.0_c_double, v, sd, st, found)
      if (found .and. trim(cols(5)) /= 'x') then
        checks = checks + 1
        if (st /= 0 .or. .not. close_to(v, expected, 1.0e-12_c_double, floor_of(expected, inputs(1:nin))) &
            .or. abs(sd) > 0.0_c_double) then
          failures = failures + 1
          print '(a, 1x, a, 1x, a)', 'u', trim(cols(1)), trim(cols(2))
        end if
        call call_u(trim(cols(1)), inputs(1:nin), labs(1:max(nlab, 1)), 0.01_c_double, v, sd, st, found)
        checks = checks + 1
        if (st /= 0 .or. sd < 0.0_c_double) failures = failures + 1
      end if
      ! the `_propagate` form: the gradient of the reference row
      call call_propagate(trim(cols(1)), inputs(1:nin), labs(1:max(nlab, 1)), 0.01_c_double, v, sd, grad, st, found)
      if (found) then
        call split(trim(cols(7)), ';', grads, ng)
        do k = 1, nin
          g0(k) = to_real(grads(k))
        end do
        checks = checks + 1
        if (st /= 0 .or. .not. close_to(v, expected, 1.0e-12_c_double, floor_of(expected, inputs(1:nin)))) failures = failures + 1
        do k = 1, nin
          checks = checks + 1
          if (abs(grad(k) - g0(k)) > 1.0e-9_c_double * (maxval(abs(g0(1:nin))) + 1.0e-300_c_double)) then
            failures = failures + 1
            print '(a, 1x, a, 1x, a, i3, 2es24.16)', 'gradient', trim(cols(1)), trim(cols(2)), k, grad(k), g0(k)
          end if
        end do
      end if
    end do
  end do
  call failures_report('replay of tests/data', failures, checks)
contains
  ! An expected value of 0 is matched to the rounding of the inputs.
  function floor_of(expected, inputs) result(x)
    real(c_double), intent(in) :: expected, inputs(:)
    real(c_double) :: x
    x = 0.0_c_double
    if (abs(expected) < 1.0e-30_c_double) x = 1.0e-12_c_double * maxval(abs(inputs))
  end function floor_of
end program test_replay
