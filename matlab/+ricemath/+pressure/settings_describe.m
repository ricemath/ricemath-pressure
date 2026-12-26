function text = settings_describe(s)
% SETTINGS_DESCRIBE  Text with each setting: key, value, unit, citation and meaning.
if nargin < 1
    s = ricemath.pressure.settings_default();
end
[~, count] = ricemath.pressure.internal.settings_call('info_count', s.block);
lines = cell(1, count);
for i = 0:count - 1
    f = cell(1, 5);
    for j = 0:4
        [~, f{j + 1}] = ricemath.pressure.internal.settings_call('info', s.block, '', '', i, j);
    end
    try
        [v, sd] = ricemath.pressure.settings_get(s, f{1});
        val = sprintf('%.17g (sd %.17g)', v, sd);
    catch
        val = '(a named set)';
    end
    lines{i + 1} = sprintf('%s = %s [%s]\n    %s\n    source: %s', f{1}, val, f{2}, f{5}, f{3});
end
text = strjoin(lines, sprintf('\n'));
end
