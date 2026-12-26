function text = settings_yaml(s)
% SETTINGS_YAML  The settings as the text of a settings file.
[~, text] = ricemath.pressure.internal.settings_call('yaml', s.block);
end
