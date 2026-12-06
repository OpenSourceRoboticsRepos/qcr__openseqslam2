function v = feature(name, varargin)
    % OSRR replication shim (GNU Octave): only feature('numcores') is used.
    if strcmpi(name, 'numcores')
        v = nproc();
    else
        v = [];
    end
end
