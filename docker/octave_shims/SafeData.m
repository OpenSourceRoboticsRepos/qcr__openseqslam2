classdef SafeData
    % OSRR replication shim (GNU Octave): upstream tools/SafeData.m derives from
    % uint16 with an enumeration block (unsupported by Octave classdef). Only the
    % static helpers are used by the headless pipeline; they are copied verbatim.
    methods (Static)
        function valid = isValid(todo)
            valid = true;
        end

        function val = noEmpty(data, emptyValue)
            if isempty(data)
                val = emptyValue;
            else
                val = data;
            end
        end

        function v = str2vector(s)
            if isempty(s)
                v = [];
            else
                v = cellfun(@(x) str2num(x), strsplit(s, ','), ...
                    'UniformOutput', false);
                v = [v{:}];
            end
        end

        function s = vector2str(v)
            s = strjoin(strsplit(strtrim(num2str(v)), ' '), ', ');
        end
    end
end
