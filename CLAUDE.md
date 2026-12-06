# CLAUDE.md

## What this is

OpenSeqSLAM2.0 (Talbot, Garg, Milford, IROS 2018): a MATLAB toolbox for exploring
SeqSLAM visual place recognition (sequence-based matching of a query traverse against
a reference traverse under changing conditions). It has interactive GUIs (`uis/`) plus a
console/headless mode and a batch parameter-sweep mode driven by `*.xml` config files.

## Layout / architecture

- `OpenSeqSLAM2.m` - entry point. No argument: setup GUI. `OpenSeqSLAM2('<cfg>.xml')`:
  load config (`tools/xml2settings.m`), derive dataset info (`SetupGUI.deriveDatasetData`),
  load ground truth (`GroundTruthPopup.getGtMatrix`), validate (`tools/evaluateConfig.m`),
  run (`bin/OpenSeqSLAMRun.m`), optionally open `ResultsGUI`.
- `bin/OpenSeqSLAMRun.m` - single or batch (sweep any numeric `config.batch.param`) runs,
  console (`uis/ProgressConsole.m`) or graphical (`uis/ProgressGUI.m`) progress, F1/P/R
  auto-optimisation of the match threshold (`tools/optimalMatch.m`), batch P/R (`tools/calcPR.m`).
- `seqslam/SeqSLAMInstance.m` - the algorithm: preprocess (gray, crop, resize,
  `patchNormalise` -> IPT `localcontrast`), difference matrix (SAD), local contrast
  enhancement (window `r_window`), sequence search (`traj` | `cone` | `hybrid`, length `d_s`,
  velocities `v_min..v_max`), match selection (`window` uniqueness `u` | `thresh`).
- `.config/*.xml` - sample configs (images_diff = default, images_same, videos_*, hybrid_search,
  no_gui, batch_with_gui, parallelised_batch). Paths use `$TOOLBOX_ROOT`.
- `datasets/samples.zip` - Nordland trimmed (summer/winter, 3576 64x32 PNGs each + ground
  truth csv/mat) and day/night .avi videos. Must be unzipped into `datasets/samples/`.
- `results/` - output (`config.xml`, `preprocessed.mat`, `diff_matrix.mat`, `matching.mat`;
  batch: `batch_results.mat` + per-value subfolders).

## Build / run (original)

MATLAB R2016b+ with the Image Processing Toolbox (`localcontrast`, `imresize`), optional
Parallel Computing Toolbox. In MATLAB: `OpenSeqSLAM2()` or `OpenSeqSLAM2('.config/no_gui.xml')`.

## Docker (OSRR replication, GNU Octave, no MATLAB)

```
docker build --progress=plain -t osrr/qcr__openseqslam2:demo .
docker run --rm --cpus=3 --name osrr_openseqslam2 osrr/qcr__openseqslam2:demo
```

- Base `gnuoctave/octave:9.4.0` + Octave Forge `image` 2.20.2 and `video` 2.1.3.
- `docker/run_demo.sh` -> `docker/octave/run_demo.m`: single images_diff run, the paper's
  sequence-length sweep (Fig. 7) via the toolbox batch mode, search-method (Fig. 8) and
  match-selection (Fig. 10) F1 curves; ends with `[demo] RESULT: PASS|FAIL`.
  Env: `DEMO_SWEEP=0`, `DEMO_SEARCH=0`, `DEMO_VIDEO=1`, `DEMO_SWEEP_VALUES="2 6 10"`;
  `-v <dir>:/out` copies results + `summary.txt`.
- `docker/octave/run_headless.m` - run any config headlessly with overrides, e.g.
  `run_headless('/opt/openseqslam2/.config/images_same.xml', 'seqslam.search.d_s', 10)`.
- `docker/octave_shims/` (first on the path; upstream files untouched): `xml2settings`,
  `settings2xml` (no xmlread/Java DOM), `SafeData` (no classdef enumeration), `localcontrast`
  (approximation: fast local Laplacian filter), `imresize` (MATLAB algorithm incl. lanczos3),
  `pad`, `gcp`/`parpool`/`feature` (serial), `datasetOpenImage` (sequential video decoding,
  Octave VideoReader cannot seek).
- GUIs are not supported in Octave (not attempted).

<!-- osrr-prebuilt-image -->
- Prebuilt image (instead of building): the fork's GitHub Actions workflow (`.github/workflows/osrr-docker.yml`)
  builds this Dockerfile on every push to `osrr-replication` and publishes it as a public package (linux/amd64):
  `docker pull ghcr.io/opensourceroboticsrepos/qcr__openseqslam2:demo`
  `docker tag ghcr.io/opensourceroboticsrepos/qcr__openseqslam2:demo osrr/qcr__openseqslam2:demo`
  then use the same `docker run` command as above. The demo itself still runs locally (data/GPU as noted above).
