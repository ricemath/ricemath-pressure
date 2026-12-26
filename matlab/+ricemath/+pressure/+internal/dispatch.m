function varargout = dispatch(spec, nout, args)
% DISPATCH  The common code of each function of the package: checks, element by element calls, errors.
%   Hand-written. It holds no formula; the MEX gateway calls the C library.
n = numel(spec.args);
sd = [];
corr = [];
while numel(args) > n && ischar(args{end - 1})
    switch lower(args{end - 1})
        case 'stddev'
            sd = args{end};
        case 'correlation'
            corr = args{end};
        otherwise
            error('ricemath:pressure:bad_call', '%s: unknown option %s', spec.name, args{end - 1});
    end
    args(end - 1:end) = [];
end
if numel(args) ~= n
    error('ricemath:pressure:bad_call', '%s: %d arguments are needed (%s), %d given', spec.name, n, strjoin(spec.args, ', '), numel(args));
end
if nout >= 2 && ~spec.has_u
    error('ricemath:pressure:unavailable', '%s: this function has no form for numbers with an uncertainty', spec.name);
end
kinds = ricemath.pressure.internal.enums();
isenum = ~cellfun('isempty', spec.groups);
for i = find(isenum)
    args{i} = enum_number(args{i}, spec.groups{i}, spec.args{i}, kinds);
end
values = args(~isenum);
vnames = spec.args(~isenum);
for i = 1:numel(values)
    v = values{i};
    if ~isnumeric(v) && ~islogical(v) || ~isreal(v)
        error('ricemath:pressure:bad_call', '%s: a real number is needed', vnames{i});
    end
    values{i} = double(v);
end
% Broadcast: a scalar goes with each element; the other arrays have one size.
sz = [1 1];
count = 1;
for i = 1:numel(values)
    if numel(values{i}) ~= 1
        if count ~= 1 && ~isequal(size(values{i}), sz)
            error('ricemath:pressure:length_mismatch', '%s: the size is not the size of the other arguments', vnames{i});
        end
        sz = size(values{i});
        count = numel(values{i});
    end
end
A = zeros(n, count);
k = 0;
for i = 1:n
    if isenum(i)
        A(i, :) = args{i};
    else
        k = k + 1;
        A(i, :) = values{k}(:).' + zeros(1, count);
    end
end
[status, out, bad, arg, reason] = ricemath_pressure_mex('call', spec.name, A);
if status ~= 0
    fail(status, arg, reason, bad, count);
end
if isempty(spec.fields)
    result = reshape(out(1, :), sz);
else
    result = struct();
    for i = 1:numel(spec.fields)
        result.(spec.fields{i}) = reshape(out(i, :), sz);
    end
end
varargout{1} = result;
if nout >= 2
    if count ~= 1
        error('ricemath:pressure:bad_call', '%s: a call with an uncertainty takes single numbers', spec.name);
    end
    v = cell2mat(values(:));
    if isempty(sd) || numel(sd) ~= numel(v)
        error('ricemath:pressure:bad_std_dev', 'StdDev: one standard deviation for each of %s', strjoin(vnames, ', '));
    end
    e = cell2mat(args(isenum)(:));
    if isempty(e)
        e = zeros(0, 1);
    end
    [status, o, w, grad, arg, reason] = ricemath_pressure_mex('propagate', spec.name, v(:), double(sd(:)), double(corr), e);
    if status ~= 0
        fail(status, arg, reason, 0, 1);
    end
    if isempty(spec.ufields)
        varargout{2} = one(o(1, :), w{1}, grad(1, :));
    else
        u = struct();
        for i = 1:numel(spec.ufields)
            u.(spec.ufields{i}) = one(o(i, :), w{i}, grad(i, :));
        end
        varargout{2} = u;
    end
end
for i = 3:nout
    varargout{i} = [];
end
end

function u = one(o, w, grad)
u = struct('value', o(1), 'std_dev', o(2), 'warning', [], 'gradient', grad);
names = {'', 'near_limit', 'outside_calibration'};
if o(3) ~= 0
    u.warning = struct('kind', names{o(3) + 1}, 'input', w);
end
end

function x = enum_number(v, group, argname, kinds)
if ischar(v)
    k = find(strcmp(v, kinds.(group).names), 1);
    if isempty(k)
        error('ricemath:pressure:out_of_range', '%s: %s is not one of %s', argname, v, strjoin(kinds.(group).names, ', '));
    end
    x = kinds.(group).values(k);
elseif isnumeric(v) && isscalar(v)
    x = double(v);
else
    error('ricemath:pressure:bad_call', '%s: a name or one number is needed', argname);
end
end

function fail(status, arg, reason, bad, count)
msg = reason;
if ~isempty(arg)
    msg = [arg ': ' reason];
end
if count > 1 && bad > 0
    msg = sprintf('%s (element %d)', msg, bad);
end
error(['ricemath:pressure:' ricemath.pressure.internal.error_kind(status)], '%s', msg);
end
