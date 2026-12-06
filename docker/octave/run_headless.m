function [results, config] = run_headless(cfg, varargin)
    % OSRR replication driver: run any OpenSeqSLAM2 *.xml config headlessly in
    % GNU Octave.
    %   [results, config] = run_headless('<root>/.config/images_diff.xml', ...
    %                                    'seqslam.search.d_s', 10, ...)
    % Extra arguments are (deep field, value) overrides. The progress UI is
    % forced to 'console', the results GUI is disabled and batch parallelisation
    % is turned off (parfor is serial in Octave anyway).
    % Image datasets go through the unmodified upstream entry point
    % OpenSeqSLAM2(<xml>). For video datasets the dataset derivation of
    % SetupGUI.deriveDatasetData needs VideoReader.getFileFormats() (absent in
    % Octave), so the same steps as OpenSeqSLAM2.m are done here with the video
    % properties read directly, then bin/OpenSeqSLAMRun.m is called.
    oss2_setup_path();
    config = xml2settings(cfg);
    for k = 1:2:numel(varargin)
        config = setDeepField(config, varargin{k}, varargin{k+1});
    end
    config.ui.progress.type = 'console';
    config.ui.results = false;
    config.batch.parallelise = false;
    if ~isvideo(config.reference.path) && ~isvideo(config.query.path)
        tmp = [tempname() '.xml'];
        settings2xml(config, tmp);
        [results, config] = OpenSeqSLAM2(tmp);
        delete(tmp);
        return;
    end
    derRef = derive(config.reference.path);
    derQuery = derive(config.query.path);
    config = SetupGUI.mergeWithDerived(config, derRef, derQuery);
    if config.ground_truth.exists
        [gt, err] = SetupGUI.loadGroundTruthMatrix(config);
        if ~isempty(err), error(['Ground truth: ' err]); end
        config.ground_truth.matrix = gt;
    end
    err = evaluateConfig(config);
    if ~isempty(err), error(['Config failed validation: ' err]); end
    results = OpenSeqSLAMRun(config);
end

function tf = isvideo(p)
    [~, ~, e] = fileparts(p);
    tf = any(strcmpi(e, {'.avi', '.mp4', '.mov', '.mkv', '.m4v', '.mpg'}));
end

function data = derive(p)
    if ~isvideo(p)
        data = SetupGUI.deriveDatasetData(p);
        return;
    end
    v = VideoReader(p);
    [~, ~, e] = fileparts(p);
    data = [];
    data.type = 'video';
    data.video.ext = e(2:end);
    data.video.frames = floor(v.Duration * v.FrameRate);
    data.video.frame_rate = v.FrameRate;
end
