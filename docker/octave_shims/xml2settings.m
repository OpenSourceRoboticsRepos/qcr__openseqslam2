function s = xml2settings(xmlLocation)
    % OSRR replication shim (GNU Octave): upstream tools/xml2settings.m uses
    % MATLAB's xmlread + Java DOM (org.apache.xerces...). This version parses the
    % same simple <seqslam-settings> format with regular expressions and builds
    % exactly the same struct (starting from emptyConfig()).
    txt = fileread(xmlLocation);
    s = emptyConfig();
    tags = regexp(txt, '<[^>?!]*>', 'match');
    stack = {};
    for k = 1:numel(tags)
        t = tags{k};
        closing = strncmp(t, '</', 2);
        selfclose = numel(t) >= 2 && strcmp(t(end-1:end), '/>');
        tag = regexp(t, '^</?([\w-]+)', 'tokens', 'once'); tag = tag{1};
        attrs = t;
        if ~any(strcmp(tag, {'settings-group', 'setting'}))
            continue;
        end
        if strcmp(tag, 'settings-group')
            if closing
                stack(end) = [];
            elseif ~selfclose
                stack{end+1} = getattr(attrs, 'name');
                if ~hasdeep(s, stack)
                    s = setfield(s, stack{:}, struct());
                end
            end
            continue;
        end
        name = getattr(attrs, 'name'); type = getattr(attrs, 'type');
        val = getattr(attrs, 'value');
        switch lower(type)
            case 'numeric'
                v = str2num(val);
            case 'boolean'
                v = logical(str2num(val));
            case 'string'
                v = val;
            case 'vector'
                v = SafeData.str2vector(val);
            otherwise
                v = [];
        end
        path = [stack {name}];
        s = setfield(s, path{:}, v);
    end

    VAR_ROOT = '$TOOLBOX_ROOT';
    if ~isempty(s.reference.path)
        s.reference.path = strrep(s.reference.path, VAR_ROOT, toolboxRoot());
    end
    if ~isempty(s.query.path)
        s.query.path = strrep(s.query.path, VAR_ROOT, toolboxRoot());
    end
    if ~isempty(s.results.path)
        s.results.path = strrep(s.results.path, VAR_ROOT, toolboxRoot());
    end
    if ~isempty(s.ground_truth.file.path)
        s.ground_truth.file.path = strrep(s.ground_truth.file.path, ...
            VAR_ROOT, toolboxRoot());
    end
end

function v = getattr(attrs, name)
    m = regexp(attrs, [name '\s*=\s*"([^"]*)"'], 'tokens', 'once');
    if isempty(m)
        v = '';
    else
        v = m{1};
        v = strrep(strrep(strrep(strrep(strrep(v, '&lt;', '<'), '&gt;', '>'), ...
            '&quot;', '"'), '&apos;', ''''), '&amp;', '&');
    end
end

function tf = hasdeep(s, path)
    tf = true;
    for k = 1:numel(path)
        if ~isstruct(s) || ~isfield(s, path{k})
            tf = false; return;
        end
        s = s.(path{k});
    end
end
