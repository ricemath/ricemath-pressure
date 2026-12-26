function [s, applied] = settings_apply_yaml(s, text)
% SETTINGS_APPLY_YAML  Apply the text of a settings file (the C library reads the text).
[s.block, applied] = ricemath.pressure.internal.settings_call('apply_yaml', s.block, text);
end
