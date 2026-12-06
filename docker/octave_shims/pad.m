function s = pad(s, n, side)
    % OSRR replication shim (GNU Octave): minimal MATLAB pad() for char input.
    if nargin < 3, side = 'right'; end
    if numel(s) >= n, return; end
    fill = repmat(' ', 1, n - numel(s));
    switch lower(side)
        case 'left',  s = [fill s];
        case 'both',  l = floor(numel(fill)/2); s = [fill(1:l) s fill(l+1:end)];
        otherwise,    s = [s fill];
    end
end
