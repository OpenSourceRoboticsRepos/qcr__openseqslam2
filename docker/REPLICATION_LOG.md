---
venue: IROS
year: 2018
repo: qcr__openseqslam2
url: https://github.com/qcr/openseqslam2
commit: 02c6ed1
paper: "OpenSeqSLAM2.0: An Open Source Toolbox for Visual Place Recognition Under Changing Conditions"
languages: MATLAB
ros: none
upstream_docker: none
replication_files: CLAUDE.md, Dockerfile, .dockerignore, docker/run_demo.sh, docker/octave/{run_demo,run_headless,oss2_setup_path}.m, docker/octave_shims/{xml2settings,settings2xml,SafeData,localcontrast,imresize,pad,gcp,parpool,feature,datasetOpenImage}.m
base_image: gnuoctave/octave:9.4.0
gpu_required: "no"
data: bundled (datasets/samples.zip, 67 MB, Nordland trimmed summer/winter 3576+3576 64x32 PNGs + ground truth; day/night .avi)
demo: "Headless Octave run of the images_diff config (Nordland summer->winter) plus the paper's sweeps on the bundled sample: sequence length d_s 2..45 via the toolbox batch mode (Fig. 7), traj/cone/hybrid search (Fig. 8), window vs threshold match selection (Fig. 10)"
run_command: docker build --progress=plain -t osrr/qcr__openseqslam2:demo . && docker run --rm --cpus=3 --name osrr_openseqslam2 osrr/qcr__openseqslam2:demo
result: success
result_detail: "images_diff 358x358: P 0.994 R 0.919 F1 0.955; d_s sweep F1 0.215/0.620/0.895/0.955/0.964/0.949/0.933 for d_s 2/6/10/15/25/35/45; peak F1 traj 0.911 > hybrid 0.824 > cone 0.413; thresh stable range 33% vs window 14%; matches the paper's qualitative trends; RESULT PASS"
fixes: GNU Octave 9.4 + Forge image/video instead of MATLAB; shims for xmlread-based xml2settings/settings2xml, SafeData (classdef enumeration), localcontrast (approximate fast local Laplacian filter), imresize lanczos3, pad, gcp/parpool/feature; sequential video decoding (Octave VideoReader cannot seek); video configs bypass VideoReader.getFileFormats
image_size: 4.65 GB
build_minutes: 1
work_minutes: 35
date: "2026-12-06"
---

## Summary

OpenSeqSLAM2.0 is a MATLAB toolbox (GUIs + console/batch mode) for SeqSLAM visual place
recognition. MATLAB is not available, so the pipeline runs headlessly in GNU Octave 9.4 (image
`gnuoctave/octave:9.4.0` + Octave Forge `image` 2.20.2 and `video` 2.1.3). The algorithm code
(`seqslam/SeqSLAMInstance.m`), the entry point `OpenSeqSLAM2('<cfg>.xml')`, `bin/OpenSeqSLAMRun.m`
(incl. batch mode and F1 auto-optimisation) and `uis/ProgressConsole.m` run unmodified. Ten small
shims in `docker/octave_shims/` stand in for missing MATLAB functions. The most important is
`localcontrast` (Image Processing Toolbox), which patch normalisation needs. The shim
approximates it, so numbers are not bit-identical to MATLAB. On the bundled Nordland
summer-to-winter sample, the default config reaches F1 0.955. The paper's three qualitative
findings on Nordland are reproduced: performance rises with sequence length, with diminishing
returns; trajectory search beats cone search; and score thresholding is more tolerant to
threshold choice than windowed uniqueness.

## Repository

- `OpenSeqSLAM2.m` entry point; `bin/` run/setup/results wrappers; `seqslam/SeqSLAMInstance.m`
  (preprocess -> SAD difference matrix -> local contrast enhancement -> sequence search
  traj/cone/hybrid -> match selection window/thresh); `tools/` helpers (XML config I/O, P/R, F1
  auto-optimisation); `uis/` GUIs (classdef, figure-based).
- `.config/*.xml`: sample configs (images_diff = default, batch_with_gui = d_s sweep 2..45, no_gui
  = day/night video in console mode, ...).
- `datasets/samples.zip` (67 MB): Nordland trimmed (every 10th frame, 64x32 RGB PNG) + ground
  truth (.csv/.mat), day/night .avi. Unzipped inside the image.
- No Dockerfile, no MEX, no deep learning.

## Steps

1. Triage: pure MATLAB, R2016b-era. Headless path: `OpenSeqSLAM2('<xml>')` with
   `ui.progress.type=console`, `ui.results=0`. MATLAB-only dependencies found: `xmlread` + Java
   DOM (`org.apache.xerces...`) in `xml2settings`; `com.mathworks.xml.XMLUtils` in `settings2xml`;
   `SafeData` is `classdef < uint16` with an `enumeration` block; IPT `localcontrast` in
   `patchNormalise`; `imresize(...,'lanczos3')`; `pad`; `gcp/parpool/feature('numcores')` (batch
   parallel); `VideoReader.getFileFormats` and seeking via `CurrentTime`.
2. Dockerfile: `FROM gnuoctave/octave:9.4.0` (already on the host), apt ffmpeg dev libs,
   `pkg install -forge image` / `video` (about 1 min), copy repo, unzip samples. Build was OK the
   first time.
3. Shims (first on the path via `docker/octave/oss2_setup_path.m`; upstream untouched):
   - `xml2settings`/`settings2xml`: regex parser and text writer for the same format. The first
     version used `regexp` tokens with optional groups, which failed with
     `error: t(4): out of bound 3` because Octave drops empty tokens. Fixed by matching whole tags.
   - `SafeData`: same static helpers, no enumeration.
   - `localcontrast(I, edgeThreshold, amount)`: fast local Laplacian filter (Aubry 2014 / Paris
     2011 remapping) with sigma = edgeThreshold, alpha = 1 - amount, beta = 1, and a noise
     smooth-step. This is an approximation of MATLAB's (closed-source) implementation.
   - `imresize`: MATLAB's separable kernel algorithm (lanczos2/3, bicubic, bilinear, nearest).
     The sample images are already 64x32, so here it is an identity.
   - `pad`, `gcp`, `parpool`, `feature`: trivial (parfor is serial in Octave).
   - `datasetOpenImage`: the Octave `video` VideoReader accepts `CurrentTime=` but does not seek
     (a test read gave sequential frames), so frames are decoded sequentially up to the requested
     frame number.
4. `run_headless.m`: loads an xml, applies overrides, forces console/no-results-GUI/serial, writes
   a temporary xml and calls the upstream `OpenSeqSLAM2(xml)`. For video datasets it repeats the
   same steps as `OpenSeqSLAM2.m`, but derives the video data directly, because
   `VideoReader.getFileFormats` is missing.
5. First run of images_diff: 80 s, P 0.994 / R 0.919. The no_gui video config also runs
   (293x324 difference matrix, 246/324 matched, no ground truth; 110 s). It is optional in the
   demo (`DEMO_VIDEO=1`).
6. `run_demo.m`: single run + the paper's sweeps (see Result). Full demo is 17 min on 1 core
   (`--cpus=3`, Octave single-threaded, CPU ~100%), with host load average about 7-9
   (uptime 18:54 -> 19:11).

Harmless Octave noise in the output: `warning: colon arguments should be scalars` (upstream
`trajMin:-1:trajMax` with vectors; MATLAB uses the first element too, same result), `isdir is
obsolete`, and `[](0x0)` printed by the upstream `disp([])` callback. The progress percentages use `\b`
backspaces; `run_demo.sh` strips them.

## Result

```
[demo] Octave 9.4.0, nproc 16
[demo] [1] images_diff.xml (Nordland summer->winter, traj, d_s=15, window match, F1 auto-opt)
[demo] [1] diff matrix 358x358, 331/358 queries matched, precision 0.994 recall 0.919 F1 0.955 (87 s)
[demo] [1] results saved by the toolbox in /opt/openseqslam2/results/sample_result: config.xml diff_matrix.mat matching.mat precision_recall.mat preprocessed.mat
[demo] [4] match selection (d_s=15): window peak F1 0.956, stable range (F1>90% peak) 14.0%; thresh peak F1 0.953, stable range 33.0%
[demo] [2] batch sweep of seqslam.search.d_s through batch_with_gui.xml (console, serial)
[demo] [2] d_s    precision recall    F1
[demo] [2] 2      0.271     0.179     0.215
[demo] [2] 6      0.625     0.615     0.620
[demo] [2] 10     0.908     0.883     0.895
[demo] [2] 15     0.994     0.919     0.955
[demo] [2] 25     1.000     0.930     0.964
[demo] [2] 35     1.000     0.902     0.949
[demo] [2] 45     1.000     0.874     0.933
[demo] [2] sweep of 7 values took 546 s; batch_results.mat in /opt/openseqslam2/results/sample_result
[demo] [2] F1 increases with sequence length (paper Fig. 7 trend): yes
[demo] [3] search traj   (d_s=10): peak F1 over score thresholds 0.911, stable range 31.0% (78 s)
[demo] [3] search cone   (d_s=10): peak F1 over score thresholds 0.413, stable range 29.0% (211 s)
[demo] [3] search hybrid (d_s=10): peak F1 over score thresholds 0.824, stable range 36.0% (94 s)
[demo] [3] trajectory >= cone on Nordland (paper Fig. 8): yes
[demo] summary and results copied to /out
[demo] RESULT: PASS
real	16m57.521s   (host load average ~7-9, --cpus=3)
```

Comparison with the paper (which reports plots on the full Nordland and Eynsham datasets,
not numbers):
- Fig. 7 (d_s 2..40): "performance improves as sequence length increases with diminishing
  returns", with the best compromise at 10-20. Here F1 rises steeply from 0.22 (2) to 0.90 (10)
  and 0.955 (15), peaks at 25, then drops slightly (0.93 at 45). The drop is plausibly due to the
  short trimmed sample (358 frames), where longer sequences lose edge queries.
- Fig. 8 (Nordland): trajectory best, cone worst. Reproduced: traj 0.911 > hybrid 0.824 > cone 0.413.
- Fig. 10: similar peak performance for both selection methods, with score thresholding
  4-6x less sensitive to the threshold. Here peaks are 0.956 vs 0.953 and the stable range is
  33% vs 14%, so thresholding is about 2.4x less sensitive. That is the same direction, with a
  smaller factor.

## How to reproduce

```
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/qcr__openseqslam2.git
cd qcr__openseqslam2
docker build --progress=plain -t osrr/qcr__openseqslam2:demo .
docker run --rm --cpus=3 --name osrr_openseqslam2 osrr/qcr__openseqslam2:demo
# quick (single run + selection curves, ~2 min):
docker run --rm --cpus=3 -e DEMO_SWEEP=0 -e DEMO_SEARCH=0 osrr/qcr__openseqslam2:demo
# also the day/night video config, and copy results to the host:
docker run --rm --cpus=3 -e DEMO_VIDEO=1 -v $PWD/out:/out osrr/qcr__openseqslam2:demo
# any config headlessly, with overrides:
docker run --rm --cpus=3 osrr/qcr__openseqslam2:demo octave-cli --eval \
  "addpath('/opt/openseqslam2/docker/octave'); r = run_headless('/opt/openseqslam2/.config/images_same.xml', 'seqslam.search.d_s', 10);"
```

## Limitations / notes

- MATLAB was not used (no licence). `localcontrast` is approximated (fast local Laplacian filter), so
  preprocessing and all downstream numbers differ from a MATLAB run, but the trends hold.
- The GUIs (`uis/*GUI.m`, popups, ResultsGUI, video export) were not attempted in Octave. Only
  the console/batch path is replicated.
- Parallel batch (`parallelised_batch.xml`) runs serially: parfor is serial in Octave, and
  `gcp`/`parpool` are shims.
- The paper's experiments use the full Nordland and Eynsham datasets (not bundled; Eynsham is not
  public in the repo). Only the bundled trimmed Nordland sample was used. The R_norm sweep (Fig. 6)
  was not run, but it can be done with `run_headless(..., 'seqslam.diff_matrix.contrast.r_window', N)`.
- Video configs: the Octave VideoReader cannot seek, so decoding is sequential. They run, but the
  samples have no ground truth to evaluate.
- CPU only; no GPU needed.
