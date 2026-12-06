#### Headless GNU Octave image for OpenSeqSLAM2.0 (Talbot, Garg, Milford, IROS 2018).
####
#### OpenSeqSLAM2 is a MATLAB toolbox (GUIs in uis/). MATLAB is not used here: the SeqSLAM
#### pipeline (seqslam/SeqSLAMInstance.m, bin/OpenSeqSLAMRun.m, ProgressConsole) runs unmodified
#### in GNU Octave 9.4 + Octave Forge "image" (and "video" for the day/night .avi samples).
#### Missing MATLAB functions are provided by small shims in docker/octave_shims/ (put first on
#### the path; no upstream file is edited): xml2settings/settings2xml (no xmlread/Java DOM),
#### SafeData (no classdef enumerations), localcontrast (Image Processing Toolbox; approximated by
#### a fast local Laplacian filter), imresize 'lanczos3', pad, gcp/parpool (serial).
####
#### Build (from the repository root):
####   docker build --progress=plain -t osrr/qcr__openseqslam2:demo .
####
#### Run the default headless demo (Nordland summer->winter, bundled samples.zip; single run of the
#### 'images_diff' config + the 'batch_with_gui' d_s sweep 2..45 in console mode; precision/recall
#### against the bundled ground truth; prints "[demo] RESULT: PASS|FAIL"):
####   docker run --rm --cpus=3 --name osrr_openseqslam2 osrr/qcr__openseqslam2:demo
#### Options (environment variables, see docker/run_demo.sh):
####   -e DEMO_SWEEP=0          skip the parameter sweep (single run only, ~2 min)
####   -e DEMO_SWEEP_VALUES="2 6 10 15 25 35 45"
####   -e DEMO_VIDEO=1          also run the 'no_gui' day/night video config (needs video pkg)
####   -v $PWD/out:/out         copy results (*.mat, config.xml, summary) to the host
#### Any config file headlessly:
####   docker run --rm --cpus=3 osrr/qcr__openseqslam2:demo \
####     octave-cli --eval "run_headless('/opt/openseqslam2/.config/images_same.xml')"
FROM gnuoctave/octave:9.4.0

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
        unzip pkg-config ffmpeg libavformat-dev libavcodec-dev libswscale-dev libavutil-dev \
    && rm -rf /var/lib/apt/lists/*

# Octave Forge packages (image: imresize/rgb2gray/...; video: VideoReader for the .avi samples)
RUN octave-cli --eval "pkg install -forge image" \
 && (octave-cli --eval "pkg install -forge video" || echo "WARNING: video package failed") \
 && octave-cli --eval "pkg list"

COPY . /opt/openseqslam2
WORKDIR /opt/openseqslam2
RUN cd datasets && unzip -q -o samples.zip && rm -rf __MACOSX && ls samples \
 && chmod +x /opt/openseqslam2/docker/run_demo.sh

ENV OSS2_ROOT=/opt/openseqslam2
CMD ["/opt/openseqslam2/docker/run_demo.sh"]
