function settings_set_default(s)
% SETTINGS_SET_DEFAULT  Make s the default settings of this session. An empty argument gives back the shipped defaults.
if isempty(s)
    ricemath.pressure.internal.default_block([]);
else
    ricemath.pressure.internal.settings_call('validate', s.block);
    ricemath.pressure.internal.default_block(s.block);
end
end
