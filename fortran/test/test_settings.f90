! Replays spec/config_cases.tsv and checks the other settings calls.
program test_settings
  use, intrinsic :: iso_c_binding, only: c_double, c_int64_t
  use ricemath_pressure
  use gen_dispatch, only: cfg_code
  use test_common, only: split, read_lines, to_real, failures_report
  implicit none
  character(len=8192), allocatable :: lines(:)
  character(len=2000) :: cols(6), chk(16), kv(2), expect(3), pair(2)
  character(len=:), allocatable :: text, yaml
  type(settings_t) :: s, s2
  integer :: i, k, n, nl, nchk, nexp, applied, line, st, failures, checks, nkv
  character(len=300) :: msg
  real(c_double) :: v, sd, ev, esd
  integer(c_int64_t) :: fp1, fp2
  failures = 0
  checks = 0
  call read_lines('../spec/config_cases.tsv', lines, nl)
  do i = 1, nl
    if (len_trim(lines(i)) == 0 .or. lines(i)(1:1) == '#') cycle
    call split(trim(lines(i)), char(9), cols, n)
    if (n < 4) cycle
    text = unescape(trim(cols(3)))
    call settings_default(s, stat=st)
    applied = -1
    line = -1
    msg = ''
    if (trim(cols(2)) == 'yaml') then
      call settings_apply_yaml(s, text, applied, stat=st, errmsg=msg, line=line)
    else
      call settings_apply_env_text(s, text, applied, stat=st, errmsg=msg, line=line)
    end if
    call split(trim(cols(4)), ' ', expect, nexp)
    checks = checks + 1
    if (trim(expect(1)) == 'ok') then
      if (st /= 0 .or. applied /= int(to_real(expect(2)))) then
        failures = failures + 1
        print '(a)', 'case ' // trim(cols(1)) // ': ' // trim(msg)
      end if
    else
      if (st /= cfg_code(trim(expect(2))) .or. line /= int(to_real(expect(3)))) then
        failures = failures + 1
        print '(a, i0, 1x, i0)', 'case ' // trim(cols(1)) // ': ' // trim(msg) // ' ', st, line
      end if
    end if
    if (n >= 5) then
      call split(trim(cols(5)), ';', chk, nchk)
      do k = 1, nchk
        if (len_trim(chk(k)) == 0) cycle
        call split(trim(chk(k)), '=', kv, nkv)
        call split(trim(kv(2)), ' ', pair, nkv)
        ev = to_real(pair(1))
        esd = to_real(pair(2))
        call settings_get(s, trim(kv(1)), v, sd, stat=st)
        checks = checks + 1
        if (st /= 0 .or. abs(v - ev) > 1.0e-15_c_double * abs(ev) .or. abs(sd - esd) > 1.0e-15_c_double * abs(esd)) then
          failures = failures + 1
          print '(a)', 'case ' // trim(cols(1)) // ': value of ' // trim(kv(1))
        end if
      end do
    end if
  end do

  ! set, set_fraction, set_named, yaml round trip, fingerprint, validate, describe
  call settings_default(s)
  call settings_set(s, 'constants.speed_of_light', 3.0e8_c_double, 5.0_c_double, stat=st)
  call settings_get(s, 'constants.speed_of_light', v, sd, stat=st)
  checks = checks + 1
  if (st /= 0 .or. abs(v - 3.0e8_c_double) > 0.0_c_double + 1.0e-6_c_double .or. abs(sd - 5.0_c_double) > 1.0e-9_c_double) &
    failures = failures + 1
  call settings_to_yaml(s, yaml, stat=st)
  call settings_default(s2)
  call settings_apply_yaml(s2, yaml, stat=st)
  call settings_fingerprint(s, fp1)
  call settings_fingerprint(s2, fp2)
  checks = checks + 1
  if (st /= 0 .or. fp1 /= fp2 .or. index(yaml, 'speed_of_light') == 0) failures = failures + 1
  call settings_validate(s, stat=st)
  checks = checks + 1
  if (st /= 0) failures = failures + 1
  call settings_set(s, 'constants.speed_of_light', -1.0_c_double, stat=st, errmsg=msg)
  checks = checks + 1
  if (st /= RM_PRESSURE_CFG_OUT_OF_RANGE .and. st /= RM_PRESSURE_ERR_OUT_OF_RANGE .and. st /= RM_PRESSURE_ERR_BAD_SETTING) then
    failures = failures + 1
    print '(a, i0, a)', 'set -1: ', st, trim(msg)
  end if
  call settings_set_fraction(s, 'constants.gravitational_constant', 1_c_int64_t, 3_c_int64_t, stat=st)
  call settings_get(s, 'constants.gravitational_constant', v, stat=st)
  checks = checks + 1
  if (st /= 0 .or. abs(v - 1.0_c_double / 3.0_c_double) > 1.0e-16_c_double) failures = failures + 1
  call settings_set_named(s, 'constants', 'codata2022', stat=st)
  checks = checks + 1
  if (st /= 0) failures = failures + 1
  call settings_apply_env_var(s, 'RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT', '3e8', applied, stat=st)
  checks = checks + 1
  if (st /= 0 .or. applied /= 1) failures = failures + 1
  call settings_apply_env_var(s, 'HOME', '/x', applied, stat=st)
  checks = checks + 1
  if (st /= 0 .or. applied /= 0) failures = failures + 1
  ! default settings of the program
  call set_default_settings(s)
  call get_default_settings(s2, stat=st)
  call settings_get(s2, 'constants.speed_of_light', v, stat=st)
  checks = checks + 1
  if (st /= 0 .or. abs(v - 3.0e8_c_double) > 1.0e-6_c_double) failures = failures + 1
  ! describe: the number of entries is read, never typed
  checks = checks + 1
  if (settings_count() < 1) failures = failures + 1
  do i = 1, settings_count()
    call settings_describe(i, RM_PRESSURE_INFO_KEY, text, stat=st)
    checks = checks + 1
    if (st /= 0 .or. len(text) == 0) failures = failures + 1
    call settings_get(s, text, v, stat=st)
    if (st /= 0) then
      ! an entry that is a set (not a number) gives an error and not a stop
      cycle
    end if
  end do
  ! an error without `stat` is read in `errmsg`
  call settings_get(s, 'no.such.key', v, stat=st, errmsg=msg)
  checks = checks + 1
  if (st == 0 .or. len_trim(msg) == 0) failures = failures + 1
  call failures_report('settings', failures, checks)
contains
  function unescape(t) result(r)
    character(len=*), intent(in) :: t
    character(len=:), allocatable :: r
    integer :: j
    r = ''
    j = 1
    do while (j <= len(t))
      if (t(j:j) == '\' .and. j < len(t)) then
        select case (t(j + 1:j + 1))
        case ('n')
          r = r // char(10)
        case ('r')
          r = r // char(13)
        case ('t')
          r = r // char(9)
        case default
          r = r // t(j:j + 1)
        end select
        j = j + 2
      else
        r = r // t(j:j)
        j = j + 1
      end if
    end do
  end function unescape
end program test_settings
