function s = settings_default()
% SETTINGS_DEFAULT  The default settings of this session (see settings_set_default).
s = struct('block', ricemath.pressure.internal.default_block());
end
