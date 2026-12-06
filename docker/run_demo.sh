#!/bin/bash
# OSRR replication: headless OpenSeqSLAM2 demo in GNU Octave (see Dockerfile header).
set -o pipefail
cd /opt/openseqslam2
echo "[demo] Octave $(octave-cli --version | head -1 | awk '{print $NF}'), nproc $(nproc)"
octave-cli --no-gui --eval "addpath('/opt/openseqslam2/docker/octave'); ok = run_demo(); exit(~ok)" 2>&1 \
  | sed -u 's/\x08//g'
exit ${PIPESTATUS[0]}
