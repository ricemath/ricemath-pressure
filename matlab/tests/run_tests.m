function run_tests()
% RUN_TESTS  Tests of the MATLAB package, run in GNU Octave: tools/gate.sh builds the MEX file first.
%   1. coverage: each function of the C header has its file and its uncertain form
%   2. replay of tests/data/*.tsv (the reference data of the other languages, read in place)
%   3. one invalid input for each function, and the error identifier and message
%   4. uncertain numbers: standard deviations, correlation, warnings
%   5. settings: replay of spec/config_cases.tsv, files, variables, default, YAML, describe
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
if isempty(root), root = '.'; end
global FAILS
FAILS = 0;
header = fileread(fullfile(root, 'capi', 'include', 'ricemath_pressure.h'));
[names, props] = header_names(header);
test_coverage(root, header, names, props);
rows = test_replay(root, names);
test_batch_replay(root);
test_fraction_replay(root);
test_invalid(root, names);
test_uncertain(root, names, props);
test_settings(root);
printf('run_tests: %d functions, %d with an uncertain form, %d reference rows, %d failures\n', ...
    numel(names), numel(props), rows, FAILS);
if FAILS > 0
    error('run_tests: %d failures', FAILS);
end
end

function check(ok, what)
global FAILS
if ~ok
    FAILS = FAILS + 1;
    printf('FAIL %s\n', what);
end
end

function [names, props] = header_names(header)
names = {};
props = {};
tok = regexp(header, 'int32_t rm_pressure_(\w+)\(', 'tokens');
for i = 1:numel(tok)
    n = tok{i}{1};
    if strncmp(n, 'settings_', 9) || (numel(n) > 6 && strcmp(n(end - 5:end), '_batch'))
        continue
    end
    if numel(n) > 10 && strcmp(n(end - 9:end), '_propagate')
        props{end + 1} = n(1:end - 10); %#ok<AGROW>
    elseif ~(numel(n) > 2 && strcmp(n(end - 1:end), '_u'))
        names{end + 1} = n; %#ok<AGROW>
    end
end
end

function test_coverage(root, header, names, props)
check(~isempty(names), 'coverage: the header gives no function');
check(~isempty(props), 'coverage: the header gives no uncertain form');
for i = 1:numel(names)
    f = fullfile(root, 'matlab', '+ricemath', '+pressure', [names{i} '.m']);
    check(exist(f, 'file') == 2, ['coverage: no file for ' names{i}]);
    if exist(f, 'file') == 2
        text = fileread(f);
        has = ~isempty(strfind(text, "'has_u', true"));
        check(has == any(strcmp(names{i}, props)), ['coverage: the uncertain form of ' names{i}]);
        check(strncmp(text, '% GENERATED', 11), ['coverage: first line of ' names{i}]);
    end
end
for i = 1:numel(props)
    check(any(strcmp(props{i}, names)), ['coverage: uncertain form without a function: ' props{i}]);
end
for k = {'settings_default', 'settings_new', 'settings_from_file', 'settings_from_env', 'settings_set_default', 'settings_yaml', 'settings_describe'}
    check(exist(fullfile(root, 'matlab', '+ricemath', '+pressure', [k{1} '.m']), 'file') == 2, ['coverage: ' k{1}]);
end
n = numel(strfind(header, 'rm_pressure_settings_apply_yaml'));
check(n > 0, 'coverage: header has no settings call');
end

function args = build_args(name, floats, tokens)
% Float arguments from the data row; a kind argument from the option tokens, in order.
spec = fileread(fullfile(fileparts(which('ricemath.pressure.lame_hoop_stress')), [name '.m']));
groups = regexp(spec, "'groups', \{\{([^}]*)\}\}", 'tokens'){1}{1};
g = strtrim(strsplit(groups, ','));
kinds = ricemath.pressure.internal.enums();
args = cell(1, numel(g));
fi = 0;
ti = 0;
for i = 1:numel(g)
    group = strrep(g{i}, "'", '');
    if isempty(group)
        fi = fi + 1;
        args{i} = floats(fi);
    else
        ti = ti + 1;
        names = kinds.(group).names;
        hit = find(cellfun(@(n) ~isempty(strfind(n, tokens{ti})), names), 1);
        args{i} = names{hit};
    end
end
end

function rows = test_replay(root, names)
rows = 0;
files = {'cylinder', 'external', 'piping', 'thickness'};
for fi = 1:numel(files)
    lines = strsplit(fileread(fullfile(root, 'tests', 'data', [files{fi} '.tsv'])), "\n");
    for li = 2:numel(lines)
        if isempty(lines{li}), continue; end
        c = strsplit(lines{li}, "\t");
        name = c{1};
        check(any(strcmp(name, names)), ['replay: unknown function ' name]);
        tokens = strsplit(c{3}, ':');
        floats = str2double(strsplit(c{4}, ';'));
        args = build_args(name, floats, tokens);
        r = feval(['ricemath.pressure.' name], args{:});
        if isstruct(r)
            got = r.(c{5});
        else
            got = r;
        end
        want = str2double(c{6});
        % A result that is zero by cancellation is compared with the scale of the inputs.
        ok = abs(got - want) <= 1e-12 * abs(want) + 1e-12 * max(abs(floats)) * (abs(want) < 1e-6 * max(abs(floats)));
        check(ok, sprintf('replay: %s %s %s: %.17g, expected %.17g', name, c{2}, c{5}, got, want));
        rows = rows + 1;
    end
end
check(rows > 0, 'replay: no reference row');
end

function test_invalid(root, names)
% One invalid input for each function: the first float argument is NaN; the error names the argument.
for i = 1:numel(names)
    n = names{i};
    spec = fileread(fullfile(root, 'matlab', '+ricemath', '+pressure', [n '.m']));
    g = strtrim(strsplit(regexp(spec, "'groups', \{\{([^}]*)\}\}", 'tokens'){1}{1}, ','));
    a = cell(1, numel(g));
    for k = 1:numel(g)
        if strcmp(g{k}, "''"), a{k} = 1; else a{k} = 0; end
    end
    a{find(strcmp(g, "''"), 1)} = NaN;
    try
        feval(['ricemath.pressure.' n], a{:});
        check(false, ['invalid: no error for ' n]);
    catch err
        check(strncmp(err.identifier, 'ricemath:pressure:', 18), ['invalid: identifier of ' n ': ' err.identifier]);
        check(any(err.message == ':'), ['invalid: the message of ' n ' names no argument: ' err.message]);
    end
end
try
    ricemath.pressure.cylinder_thickness_hoop(1, 2, 3);
    check(false, 'invalid: wrong count');
catch err
    check(strcmp(err.identifier, 'ricemath:pressure:bad_call'), 'invalid: bad_call');
end
try
    ricemath.pressure.thin_wall_membrane_stresses(1e6, 0.5, 0.01, 'cube', 'closed');
    check(false, 'invalid: kind name');
catch err
    check(strcmp(err.identifier, 'ricemath:pressure:out_of_range'), 'invalid: kind name');
end
try
    ricemath.pressure.cylinder_thickness_hoop([1 2], [1 2 3], 1, 1);
    check(false, 'invalid: sizes');
catch err
    check(strcmp(err.identifier, 'ricemath:pressure:length_mismatch'), 'invalid: sizes');
end
end

function test_uncertain(root, names, props)
% For each uncertain form: the value is the value of the plain call, the standard deviation is at least 0.
lines = strsplit(fileread(fullfile(root, 'tests', 'data', 'thickness.tsv')), "\n");
done = 0;
for li = 2:numel(lines)
    if isempty(lines{li}), continue; end
    c = strsplit(lines{li}, "\t");
    if ~any(strcmp(c{1}, props)) || any(strcmp(c{1}, names(1:0))), continue; end
    args = build_args(c{1}, str2double(strsplit(c{4}, ';')), strsplit(c{3}, ':'));
    isf = cellfun(@isnumeric, args);
    sd = 1e-3 * abs([args{isf}]);
    [r, u] = feval(['ricemath.pressure.' c{1}], args{:}, 'StdDev', sd);
    if isstruct(r)
        check(u.(c{5}).value == r.(c{5}) && u.(c{5}).std_dev >= 0, ['uncertain: ' c{1}]);
    else
        check(u.value == r && u.std_dev >= 0 && numel(u.gradient) == numel(sd), ['uncertain: ' c{1}]);
    end
    done = done + 1;
end
check(done > 0, 'uncertain: no row');
% A known case: sigma = p r / t with a standard deviation on p only.
[r, u] = ricemath.pressure.cylinder_thickness_hoop(5e6, 0.5, 1.4e8, 0.85, 'StdDev', [5e4 0 0 0]);
check(abs(u.std_dev - abs(u.gradient(1)) * 5e4) <= 1e-9 * u.std_dev && u.std_dev > 0, 'uncertain: one standard deviation');
[~, u2] = ricemath.pressure.cylinder_thickness_hoop(5e6, 0.5, 1.4e8, 0.85, 'StdDev', [5e4 1e-3 0 0], 'Correlation', eye(4));
check(u2.std_dev >= u.std_dev, 'uncertain: a second source adds');
try
    ricemath.pressure.cylinder_thickness_hoop(5e6, 0.5, 1.4e8, 0.85, 'StdDev', [-1 0 0 0]);
    [~, ~] = ricemath.pressure.cylinder_thickness_hoop(5e6, 0.5, 1.4e8, 0.85, 'StdDev', [-1 0 0 0]);
    check(false, 'uncertain: negative standard deviation');
catch err
    check(strcmp(err.identifier, 'ricemath:pressure:bad_std_dev'), ['uncertain: id ' err.identifier]);
end
try
    [~, ~] = ricemath.pressure.pipe_order_thickness(1, 0.1);
    check(false, 'uncertain: missing StdDev');
catch err
    check(strcmp(err.identifier, 'ricemath:pressure:bad_std_dev'), 'uncertain: missing StdDev');
end
end

function test_settings(root)
unesc = @(s) strrep(strrep(strrep(s, '\n', "\n"), '\r', "\r"), '\t', "\t");
lines = strsplit(fileread(fullfile(root, 'spec', 'config_cases.tsv')), "\n");
cases = 0;
for li = 1:numel(lines)
    if isempty(lines{li}) || lines{li}(1) == '#', continue; end
    c = strsplit(lines{li}, "\t");
    id = c{1};
    s = ricemath.pressure.settings_new();
    w = strsplit(c{4}, ' ');
    try
        if strcmp(c{2}, 'yaml')
            [s2, n] = ricemath.pressure.settings_apply_yaml(s, unesc(c{3}));
        else
            [s2, n] = ricemath.pressure.settings_apply_env_text(s, unesc(c{3}));
        end
        check(strcmp(w{1}, 'ok') && n == str2double(w{2}), ['config ' id ': applied ' num2str(n) ', expected ' c{4}]);
        s = s2;
    catch err
        check(strcmp(w{1}, 'error'), ['config ' id ': unexpected error ' err.message]);
        m = regexp(err.message, '^line (\d+):', 'tokens');
        check(~isempty(m) && strcmp(m{1}{1}, w{3}), ['config ' id ': line, expected ' w{3} ', message ' err.message]);
        check(strcmp(err.identifier(1:18), 'ricemath:pressure:'), ['config ' id ': identifier']);
    end
    if numel(c) >= 5
        for chk = strsplit(c{5}, ';')
            if isempty(chk{1}), continue; end
            kv = strsplit(chk{1}, '=');
            vs = strsplit(kv{2}, ' ');
            [v, sd] = ricemath.pressure.settings_get(s, kv{1});
            check(v == str2double(vs{1}) && sd == str2double(vs{2}), ['config ' id ' ' kv{1}]);
        end
    end
    cases = cases + 1;
end
check(cases > 0, 'config: no case');
% File, variables, default, YAML, describe.
s = ricemath.pressure.settings_new();
y = ricemath.pressure.settings_yaml(s);
check(ischar(y) && ~isempty(y), 'settings: yaml');
d = tempname();
mkdir(d);
f = fullfile(d, 'ricemath.yml');
fid = fopen(f, 'w'); fputs(fid, sprintf('pressure:\n  constants.gravitational_constant: 6.7e-11\n')); fclose(fid);
s = ricemath.pressure.settings_from_file(f);
check(ricemath.pressure.settings_get(s, 'constants.gravitational_constant') == 6.7e-11, 'settings: from file');
s3 = ricemath.pressure.settings_apply_yaml(ricemath.pressure.settings_new(), ricemath.pressure.settings_yaml(s));
check(strcmp(ricemath.pressure.settings_fingerprint(s), ricemath.pressure.settings_fingerprint(s3)), 'settings: yaml round trip');
setenv('RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT', '3e8');
s = ricemath.pressure.settings_from_env();
check(ricemath.pressure.settings_get(s, 'constants.speed_of_light') == 3e8, 'settings: from variables');
setenv('RICEMATH_PRESSURE_CONSTANTS__SPEED_OF_LIGHT');
ricemath.pressure.settings_set_default(s);
check(ricemath.pressure.settings_get(ricemath.pressure.settings_default(), 'constants.speed_of_light') == 3e8, 'settings: set default');
ricemath.pressure.settings_set_default([]);
check(ricemath.pressure.settings_get(ricemath.pressure.settings_default(), 'constants.speed_of_light') == 299792458, 'settings: reset default');
t = ricemath.pressure.settings_describe();
check(ischar(t) && ~isempty(strfind(t, 'constants')), 'settings: describe');
try
    ricemath.pressure.settings_get(ricemath.pressure.settings_new(), 'no.such.key');
    check(false, 'settings: unknown key');
catch err
    check(strncmp(err.identifier, 'ricemath:pressure:', 18), 'settings: unknown key');
end
end

function test_batch_replay(root)
% Given oracle rows, when the eight batch equivalents receive arrays, then shapes and values replay.
names = {'cylinder_pressure_hoop', 'cylinder_thickness_hoop', 'pipe_bending_stress', ...
    'pipe_displacement_stress', 'pipe_pressure_thickness', 'pipe_pressure_thickness_simple', ...
    'saddle_longitudinal_stress', 'saddle_shear_stress'};
seen = false(size(names));
for file = {'thickness', 'piping'}
    lines = strsplit(fileread(fullfile(root, 'tests', 'data', [file{1} '.tsv'])), "\n");
    for li = 2:numel(lines)
        if isempty(lines{li}), continue; end
        c = strsplit(lines{li}, "\t");
        hit = find(strcmp(c{1}, names), 1);
        if isempty(hit), continue; end
        seen(hit) = true;
        values = str2double(strsplit(c{4}, ';'));
        args = num2cell(values);
        want = str2double(c{6});
        for shape = {[1 3], [3 1], [2 2], [0 2]}
            % Every argument can carry the array while the others broadcast.
            for ai = 1:numel(args)
                a = args;
                a{ai} = repmat(args{ai}, shape{1});
                got = feval(['ricemath.pressure.' c{1}], a{:});
                check(isequal(size(got), shape{1}), ['batch shape: ' c{1}]);
                check(all(abs(got(:) - want) <= 1e-12 * abs(want)), ['batch replay: ' c{1} ' ' c{2}]);
                scalar = feval(['ricemath.pressure.' c{1}], args{:});
                check(all(got(:) == scalar), ['batch scalar bits: ' c{1}]);
            end
        end
        a = cellfun(@(v) repmat(v, 2, 2), args, 'UniformOutput', false);
        got = feval(['ricemath.pressure.' c{1}], a{:});
        check(isequal(size(got), [2 2]) && all(abs(got(:) - want) <= 1e-12 * abs(want)), ['batch all arrays: ' c{1}]);
        invalid = args;
        invalid{1} = NaN;
        scalar_id = '';
        scalar_message = '';
        try
            feval(['ricemath.pressure.' c{1}], invalid{:});
            check(false, ['batch scalar error absent: ' c{1}]);
        catch err
            scalar_id = err.identifier;
            scalar_message = err.message;
        end
        for bad = 1:3
            a = args;
            a{1} = repmat(args{1}, 1, 3);
            a{1}(bad) = NaN;
            try
                feval(['ricemath.pressure.' c{1}], a{:});
                check(false, ['batch error absent: ' c{1}]);
            catch err
                check(strcmp(err.identifier, scalar_id) && ...
                    strcmp(err.message, sprintf('%s (element %d)', scalar_message, bad)), ['batch error index: ' c{1}]);
            end
        end
        a = args;
        a{1} = repmat(args{1}, 1, 2);
        a{2} = repmat(args{2}, 2, 1);
        try
            feval(['ricemath.pressure.' c{1}], a{:});
            check(false, ['batch mismatch absent: ' c{1}]);
        catch err
            check(strcmp(err.identifier, 'ricemath:pressure:length_mismatch'), ['batch mismatch: ' c{1}]);
        end
    end
end
check(all(seen), 'batch replay: every mapped function has oracle rows');
end

function test_fraction_replay(root)
% Given generated fractions, when settings are set, then exact bits and zero uncertainty replay.
s = ricemath.pressure.settings_new();
key = 'constants.gravitational_constant';
original = s;
lines = strsplit(fileread(fullfile(root, 'tests', 'fixtures', 'exact_numbers.tsv')), "\n");
rows = 0;
for li = 2:numel(lines)
    if isempty(lines{li}), continue; end
    c = strsplit(lines{li}, "\t");
    if strcmp(c{2}, '-'), continue; end
    num = int64(str2double(c{2}));
    den = int64(str2double(c{3}));
    if num < 0
        try
            ricemath.pressure.settings_set_fraction(s, key, num, den);
            check(false, ['fraction negative setting accepted: ' c{1}]);
        catch err
            check(strcmp(err.identifier, 'ricemath:pressure:out_of_range'), ['fraction negative setting: ' c{1}]);
        end
    else
        s = ricemath.pressure.settings_set(s, key, double(num), double(den));
        s = ricemath.pressure.settings_set_fraction(s, key, num, den);
        [value, sd] = ricemath.pressure.settings_get(s, key);
        check(strcmp(num2hex(value), c{4}) && sd == 0, ['fraction replay: ' c{1}]);
    end
    rows = rows + 1;
end
check(rows > 0, 'fraction replay: rows');
% Given invalid integers or a key, when set_fraction fails, then the caller settings stay intact.
for pair = { {int64(1), int64(0)}, {int64(1), -int64(1)}, ...
        {intmax('int64'), int64(1)}, {intmin('int64'), int64(1)}, ...
        {int64(1), intmax('int64')}, ...
        {bitshift(int64(1), 53) + int64(1), int64(1)}, ...
        {int64(1), bitshift(int64(1), 53) + int64(1)} }
    before = s;
    try
        s = ricemath.pressure.settings_set_fraction(s, key, pair{1}{:});
        check(false, 'fraction invalid integer accepted');
    catch err
        check(strcmp(err.identifier, 'ricemath:pressure:bad_number'), 'fraction invalid integer');
    end
    check(isequal(s, before), 'fraction failure preserves settings');
end
for pair = { {1, int64(1)}, {int64(1), 1}, {[int64(1) int64(2)], int64(1)} }
    try
        ricemath.pressure.settings_set_fraction(s, key, pair{1}{:});
        check(false, 'fraction non-scalar or non-int64 accepted');
    catch err
        check(strcmp(err.identifier, 'ricemath:pressure:bad_call'), 'fraction integer type validation');
    end
end
try
    ricemath.pressure.settings_set_fraction(s, 'no.such.key', int64(1), int64(1));
    check(false, 'fraction unknown key accepted');
catch err
    check(strcmp(err.identifier, 'ricemath:pressure:unknown_key'), 'fraction unknown key');
end
check(isequal(original, ricemath.pressure.settings_new()), 'fraction caller copy unchanged');
end
