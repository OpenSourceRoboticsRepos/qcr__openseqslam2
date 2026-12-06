function img = datasetOpenImage(ds_config, index, numbers, varargin)
    % OSRR replication shim (GNU Octave): identical to tools/datasetOpenImage.m
    % for image datasets. For videos, the Octave Forge 'video' package
    % VideoReader ignores writes to CurrentTime (no seeking), so frames are
    % decoded sequentially from the start until frame numbers(index) (the
    % reader is reopened if an earlier frame is requested).
    persistent vr vpath vpos
    if strcmp('video', ds_config.type)
        target = numbers(index);  % 1-based frame number
        if isempty(vr) || ~strcmp(vpath, ds_config.path) || target <= vpos
            vr = VideoReader(ds_config.path); vpath = ds_config.path; vpos = 0;
        end
        while vpos < target
            if ~vr.hasFrame()
                error('datasetOpenImage shim: frame %d beyond end of %s', target, vpath);
            end
            img = vr.readFrame(); vpos = vpos + 1;
        end
    else
        info = ds_config.(ds_config.type);
        img = imread(datasetPictureInfo(ds_config.path, info.token_start, ...
            info.token_end, numbers(index), info.numbers(end), 0));
    end
end
