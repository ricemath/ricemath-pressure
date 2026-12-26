function [s, applied] = settings_apply_env_text(s, text)
% SETTINGS_APPLY_ENV_TEXT  Apply the text of a .env file (lines NAME=value).
[s.block, applied] = ricemath.pressure.internal.settings_call('apply_env_text', s.block, text);
end
