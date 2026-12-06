function ok = run_demo()
    % OSRR replication demo for OpenSeqSLAM2.0 (headless, GNU Octave).
    % Uses the bundled datasets/samples.zip (Nordland trimmed summer->winter,
    % 358 x 358 images after subsample_factor 10, ground truth .mat).
    %  [1] single run of .config/images_diff.xml (traj search, d_s = 15,
    %      windowed match selection auto-optimised for F1)
    %  [2] paper Fig. 7: sequence length sweep through the toolbox batch mode
    %      (.config/batch_with_gui.xml, d_s = 2 6 10 15 25 35 45)
    %  [3] paper Fig. 8: search methods traj / cone / hybrid (d_s = 10),
    %      F1 vs. score-threshold curves
    %  [4] paper Fig. 10: match selection windowed-uniqueness vs. score
    %      threshold (F1 curves, % of range with F1 > 90% of peak)
    %  [5] optional: .config/no_gui.xml day/night video config (no ground truth)
    root = oss2_setup_path();
    cfgdir = fullfile(root, '.config');
    outdir = getenv('DEMO_OUT'); if isempty(outdir), outdir = '/out'; end
    doSweep = ~strcmp(getenv('DEMO_SWEEP'), '0');
    doSearch = ~strcmp(getenv('DEMO_SEARCH'), '0');
    doVideo = strcmp(getenv('DEMO_VIDEO'), '1');
    sweepVals = str2num(getenv('DEMO_SWEEP_VALUES'));
    ok = true; summary = {};
    say = @(varargin) fprintf('[demo] %s\n', sprintf(varargin{:}));

    % ---------------------------------------------------------------- [1]
    say('[1] images_diff.xml (Nordland summer->winter, traj, d_s=15, window match, F1 auto-opt)');
    t0 = tic;
    [r, c] = run_headless(fullfile(cfgdir, 'images_diff.xml'));
    t1 = toc(t0);
    gt = c.ground_truth.matrix;
    m = r.matching.selected.matches;
    [p, rc] = calcPR(m, gt); f1 = f1score(p, rc);
    say('[1] diff matrix %dx%d, %d/%d queries matched, precision %.3f recall %.3f F1 %.3f (%.0f s)', ...
        size(r.diff_matrix.base, 1), size(r.diff_matrix.base, 2), sum(~isnan(m)), numel(m), p, rc, f1, t1);
    summary{end+1} = sprintf('single images_diff: P=%.3f R=%.3f F1=%.3f', p, rc, f1);
    ok = ok && f1 > 0.5;
    files = dir(c.results.path);
    say('[1] results saved by the toolbox in %s: %s', c.results.path, strjoin({files(~[files.isdir]).name}, ' '));

    % ---------------------------------------------------------------- [4]
    [cw, fw] = selectionCurve(r.matching.all, gt, 'window', c.seqslam.matching.method_window.r_window);
    [ct, ft] = selectionCurve(r.matching.all, gt, 'thresh', []);
    say('[4] match selection (d_s=15): window peak F1 %.3f, stable range (F1>90%% peak) %.1f%%; thresh peak F1 %.3f, stable range %.1f%%', ...
        max(fw), stableRange(fw), max(ft), stableRange(ft));
    summary{end+1} = sprintf('match selection: window peakF1=%.3f stable=%.1f%%; thresh peakF1=%.3f stable=%.1f%%', ...
        max(fw), stableRange(fw), max(ft), stableRange(ft));

    % ---------------------------------------------------------------- [2]
    if doSweep
        say('[2] batch sweep of seqslam.search.d_s through batch_with_gui.xml (console, serial)');
        args = {};
        if ~isempty(sweepVals), args = {'batch.values', sweepVals}; end
        t0 = tic;
        [rb, cb] = run_headless(fullfile(cfgdir, 'batch_with_gui.xml'), args{:});
        t2 = toc(t0);
        f1s = f1score(rb.precisions, rb.recalls); f1s(isnan(f1s)) = 0;
        say('[2] %-6s %-9s %-9s %-9s', 'd_s', 'precision', 'recall', 'F1');
        for k = 1:numel(rb.batch_values)
            say('[2] %-6g %-9.3f %-9.3f %-9.3f', rb.batch_values(k), rb.precisions(k), rb.recalls(k), f1s(k));
        end
        say('[2] sweep of %d values took %.0f s; batch_results.mat in %s', numel(rb.batch_values), t2, cb.results.path);
        trend = f1s(end) > f1s(1);
        say('[2] F1 increases with sequence length (paper Fig. 7 trend): %s', yesno(trend));
        summary{end+1} = sprintf('d_s sweep %s: F1 %s', mat2str(rb.batch_values), mat2str(round(f1s*1000)/1000));
        ok = ok && trend;
    end

    % ---------------------------------------------------------------- [3]
    if doSearch
        methods = {'traj', 'cone', 'hybrid'}; peaks = zeros(1, 3);
        for k = 1:3
            t0 = tic;
            [rs, cs] = run_headless(fullfile(cfgdir, 'images_diff.xml'), ...
                'seqslam.search.method', methods{k}, 'seqslam.search.d_s', 10, ...
                'results.path', fullfile(root, 'results', ['search_' methods{k}]));
            [~, fs] = selectionCurve(rs.matching.all, gt, 'thresh', []);
            peaks(k) = max(fs);
            say('[3] search %-6s (d_s=10): peak F1 over score thresholds %.3f, stable range %.1f%% (%.0f s)', ...
                methods{k}, peaks(k), stableRange(fs), toc(t0));
        end
        say('[3] trajectory >= cone on Nordland (paper Fig. 8): %s', yesno(peaks(1) >= peaks(2)));
        summary{end+1} = sprintf('search peak F1 (d_s=10): traj=%.3f cone=%.3f hybrid=%.3f', peaks);
    end

    % ---------------------------------------------------------------- [5]
    if doVideo
        t0 = tic;
        [rv, cv] = run_headless(fullfile(cfgdir, 'no_gui.xml'));
        mv = rv.matching.selected.matches;
        say('[5] no_gui.xml day/night video: diff matrix %dx%d, %d/%d queries matched (no ground truth) (%.0f s)', ...
            size(rv.diff_matrix.base, 1), size(rv.diff_matrix.base, 2), sum(~isnan(mv)), numel(mv), toc(t0));
        summary{end+1} = sprintf('video no_gui: %d/%d matched', sum(~isnan(mv)), numel(mv));
    end

    if exist(outdir, 'dir')
        fid = fopen(fullfile(outdir, 'summary.txt'), 'w');
        fprintf(fid, '%s\n', summary{:}); fclose(fid);
        copyfile(fullfile(root, 'results'), fullfile(outdir, 'results'));
        say('summary and results copied to %s', outdir);
    end
    if ok
        say('RESULT: PASS');
    else
        say('RESULT: FAIL');
    end
end

function s = yesno(b)
    if b, s = 'yes'; else, s = 'no'; end
end

function [vals, f1s] = selectionCurve(am, gt, method, rwin)
    % Sweep the match selection parameter over its full valid range (like
    % tools/optimalMatch.m, but 100 steps) and return F1 per value.
    if strcmp(method, 'window')
        best = SeqSLAMInstance.usFromMatches(am.min_scores, rwin);
    else
        best = min(am.min_scores);
    end
    best = best(~isnan(best) & ~isinf(best));
    vals = linspace(min(best), max(best), 100);
    f1s = zeros(size(vals));
    for k = 1:numel(vals)
        if strcmp(method, 'window')
            s = SeqSLAMInstance.thresholdWindowed(am, rwin, vals(k));
        else
            s = SeqSLAMInstance.thresholdBasic(am, vals(k));
        end
        if all(isnan(s.matches)), continue; end
        [p, r] = calcPR(s.matches, gt);
        f = f1score(p, r);
        if ~isnan(f), f1s(k) = f; end
    end
end

function pct = stableRange(f1s)
    pct = 100 * mean(f1s > 0.9 * max(f1s));
end
