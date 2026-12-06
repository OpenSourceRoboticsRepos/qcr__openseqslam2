function root = oss2_setup_path()
    % OSRR replication: put the toolbox on the Octave path (like
    % tools/toolboxInit.m) with the Octave shims in front, and load packages.
    pkg load image;
    try
        pkg load video;
    catch
        warning('Octave video package not available (video datasets disabled)');
    end
    root = getenv('OSS2_ROOT');
    if isempty(root)
        root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    end
    ws = warning('off', 'all');
    addpath(genpath(root));
    for d = {'.git', '.config', '.persistent', 'datasets', 'results', 'docker'}
        p = fullfile(root, d{1});
        if exist(p, 'dir'), rmpath(genpath(p)); end
    end
    warning(ws);
    addpath(fullfile(root, 'docker', 'octave'));
    addpath(fullfile(root, 'docker', 'octave_shims'));  % shims shadow upstream
end
