function settings2xml(s, saveLocation)
    % OSRR replication shim (GNU Octave): upstream tools/settings2xml.m uses
    % com.mathworks.xml.XMLUtils + xmlwrite. This writes the same format as text.
    VAR_ROOT = '$TOOLBOX_ROOT';
    s.reference.path = strrep(s.reference.path, toolboxRoot(), VAR_ROOT);
    s.query.path = strrep(s.query.path, toolboxRoot(), VAR_ROOT);
    s.results.path = strrep(s.results.path, toolboxRoot(), VAR_ROOT);
    if ~isempty(s.ground_truth.file.path)
        s.ground_truth.file.path = strrep(s.ground_truth.file.path, ...
            toolboxRoot(), VAR_ROOT);
    end
    out = sprintf('<?xml version="1.0" encoding="utf-8"?>\n<seqslam-settings>\n');
    out = [out writeRecursive(s, '   ')];
    out = [out sprintf('</seqslam-settings>\n')];
    fid = fopen(saveLocation, 'w');
    if fid < 0
        error(['Could not write ' saveLocation]);
    end
    fputs(fid, out);
    fclose(fid);
end

function out = writeRecursive(s, ind)
    out = '';
    fs = fieldnames(s);
    for k = 1:numel(fs)
        x = s.(fs{k});
        if isstruct(x)
            if isempty(fieldnames(x))
                out = [out sprintf('%s<settings-group name="%s"/>\n', ind, fs{k})];
            else
                inner = writeRecursive(x, [ind '   ']);
                if isempty(inner)
                    out = [out sprintf('%s<settings-group name="%s"/>\n', ind, fs{k})];
                else
                    out = [out sprintf('%s<settings-group name="%s">\n', ind, fs{k}) ...
                        inner sprintf('%s</settings-group>\n', ind)];
                end
            end
        elseif isempty(x)
            continue;
        elseif ischar(x)
            out = [out sprintf('%s<setting name="%s" type="string" value="%s"/>\n', ...
                ind, fs{k}, esc(x))];
        elseif isscalar(x) && islogical(x)
            out = [out sprintf('%s<setting name="%s" type="boolean" value="%s"/>\n', ...
                ind, fs{k}, num2str(x))];
        elseif isscalar(x) && isnumeric(x)
            out = [out sprintf('%s<setting name="%s" type="numeric" value="%s"/>\n', ...
                ind, fs{k}, num2str(x))];
        elseif isvector(x) && isnumeric(x)
            out = [out sprintf('%s<setting name="%s" type="vector" value="%s"/>\n', ...
                ind, fs{k}, SafeData.vector2str(x))];
        end
    end
end

function x = esc(x)
    x = strrep(strrep(strrep(strrep(x, '&', '&amp;'), '<', '&lt;'), '>', '&gt;'), '"', '&quot;');
end
