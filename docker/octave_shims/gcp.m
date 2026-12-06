function p = gcp(varargin)
    % OSRR replication shim (GNU Octave): no Parallel Computing Toolbox; parfor
    % runs serially in Octave, so report a (dummy) existing pool.
    p = 1;
end
