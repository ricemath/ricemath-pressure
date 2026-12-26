function s = settings_set(s, key, value, std_dev)
% SETTINGS_SET  Set a number (and an optional standard deviation) by key; a char value selects a named set.
if ischar(value)
    s.block = ricemath.pressure.internal.settings_call('set_named', s.block, key, value);
else
    if nargin < 4
        std_dev = 0;
    end
    s.block = ricemath.pressure.internal.settings_call('set', s.block, key, '', double(value), double(std_dev));
end
end
