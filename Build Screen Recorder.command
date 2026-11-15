#!/bin/bash
# © Computational Classnotes · CC BY-NC-SA 4.0
# Double-click to build and launch Screen Recorder.
cd "$(dirname "$0")"
./build.sh 2>&1 | tee build.log
STATUS=${PIPESTATUS[0]}
echo "EXIT=$STATUS" >> build.log
if [ "$STATUS" -eq 0 ]; then open "build/Screen Recorder.app"; fi
