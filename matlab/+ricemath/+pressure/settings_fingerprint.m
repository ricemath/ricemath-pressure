function text = settings_fingerprint(s)
% SETTINGS_FINGERPRINT  The fingerprint of the settings (16 hex digits).
[~, text] = ricemath.pressure.internal.settings_call('fingerprint', s.block);
end
