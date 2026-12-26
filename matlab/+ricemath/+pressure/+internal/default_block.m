function block = default_block(new)
% DEFAULT_BLOCK  The default settings of the session. A call with an argument replaces it; [] resets it.
persistent current
if nargin == 1
    if isempty(new)
        current = [];
    else
        current = new;
    end
end
if isempty(current)
    block = ricemath.pressure.internal.settings_call('default', zeros(1, 0, 'uint8'));
else
    block = current;
end
end
