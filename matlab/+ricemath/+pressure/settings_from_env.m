function s = settings_from_env(base)
% SETTINGS_FROM_ENV  Settings from the variables RICEMATH_PRESSURE_*: the shipped defaults (or base), then the variables.
%   The name of a key is the key in capitals with __ for each dot (RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT).
if nargin < 1
    base = ricemath.pressure.settings_new();
end
s = base;
[~, count] = ricemath.pressure.internal.settings_call('info_count', s.block);
for i = 0:count - 1
    [~, key] = ricemath.pressure.internal.settings_call('info', s.block, '', '', i, 0);
    name = ['RICEMATH_PRESSURE_' upper(strrep(key, '.', '__'))];
    value = getenv(name);
    if ~isempty(value)
        s.block = ricemath.pressure.internal.settings_call('apply_env_var', s.block, name, value);
    end
end
end
