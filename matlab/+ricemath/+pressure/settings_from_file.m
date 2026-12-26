function s = settings_from_file(path, base)
% SETTINGS_FROM_FILE  Settings from a file: the shipped defaults (or base), then the file.
%   A file with the ending .env has lines NAME=value; each other file is a settings file.
if nargin < 2
    base = ricemath.pressure.settings_new();
end
text = fileread(path);
if numel(path) >= 4 && strcmp(path(end - 3:end), '.env')
    s = ricemath.pressure.settings_apply_env_text(base, text);
else
    s = ricemath.pressure.settings_apply_yaml(base, text);
end
end
