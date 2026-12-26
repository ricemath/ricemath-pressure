function [block, result, line] = settings_call(op, block, s1, s2, v1, v2)
% SETTINGS_CALL  One call of the settings of the C library; an error has the identifier ricemath:pressure:<kind>.
if nargin < 3, s1 = ''; end
if nargin < 4, s2 = ''; end
if nargin < 5, v1 = 0; end
if nargin < 6, v2 = 0; end
[status, block, result, arg, reason, line] = ricemath_pressure_mex('settings', op, block, s1, s2, v1, v2);
if status ~= 0
    msg = reason;
    if ~isempty(arg)
        msg = [arg ': ' reason];
    end
    if line > 0
        msg = sprintf('line %d: %s', line, msg);
    end
    error(['ricemath:pressure:' ricemath.pressure.internal.error_kind(status)], '%s', msg);
end
end
