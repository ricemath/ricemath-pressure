function s = settings_new()
% SETTINGS_NEW  The settings of the library as shipped (the same defaults in each language).
s = struct('block', ricemath.pressure.internal.settings_call('default', zeros(1, 0, 'uint8')));
end
