function [value, std_dev] = settings_get(s, key)
% SETTINGS_GET  A number of the settings by key, and its standard deviation.
[~, r] = ricemath.pressure.internal.settings_call('get', s.block, key);
value = r(1);
std_dev = r(2);
end
