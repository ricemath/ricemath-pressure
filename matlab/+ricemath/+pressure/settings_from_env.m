function s = settings_from_env(base)
% SETTINGS_FROM_ENV  Settings from the variables RICEMATH_PRESSURE_*: the shipped defaults (or base), then the variables.
%   The name of a variable is the key in capitals with __ for each dot (RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT);
%   a name with _SD at the end gives the standard deviation. A variable of a set (RICEMATH_PRESSURE_CONSTANTS) goes first.
if nargin < 1
    base = ricemath.pressure.settings_new();
end
s = base;
% The keys are those of the settings text that the C library writes.
lines = strsplit(ricemath.pressure.settings_yaml(s), "\n");
path = {};
sets = {};
leaves = {};
for i = 1:numel(lines)
    m = regexp(lines{i}, '^(?<indent> *)(?<key>[A-Za-z0-9_.]+):\s*(?<rest>.*)$', 'names', 'once');
    if isempty(m) || isempty(fieldnames(m)), continue; end
    t = {m.indent, m.key, m.rest};
    depth = numel(t{1}) / 2;
    path = path(1:min(depth, numel(path)));
    path{depth + 1} = t{2}; %#ok<AGROW>
    value = strtrim(regexprep(t{3}, '#.*$', ''));
    if depth < 1 || strcmp(t{2}, 'set'), continue; end
    key = strjoin(path(2:end), '.');
    if isempty(value)
        sets{end + 1} = key; %#ok<AGROW>
    else
        leaves{end + 1} = key; %#ok<AGROW>
        leaves{end + 1} = [key '_sd']; %#ok<AGROW>
    end
end
for key = [sets, leaves]
    name = ['RICEMATH_PRESSURE_' upper(strrep(key{1}, '.', '__'))];
    value = getenv(name);
    if ~isempty(value)
        s.block = ricemath.pressure.internal.settings_call('apply_env_var', s.block, name, value);
    end
end
end
