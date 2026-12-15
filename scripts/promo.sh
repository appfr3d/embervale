#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 scripts/score.py
font=${TITLE_FONT:-/usr/share/fonts/opentype/urw-base35/C059-Roman.otf}
test -f "$font"
subtitle="A settlement takes root"
out=Embervale
if [[ ${1:-} == siege ]]; then
  subtitle="Siege of the Southern Hall"
  out=Embervale-Siege
fi
ffmpeg -y -v error -i build/capture.avi -i build/score.wav -map 0:v -map 1:a \
 -vf "fade=in:d=0.32,drawbox=x=0:y=0:w=iw:h=ih:c=0x071525@0.52:t=fill:enable='gte(t,15)',drawtext=fontfile=$font:text='E M B E R V A L E':fontsize=82:x=(w-tw)/2:y=(h-th)/2-25:fontcolor=0xffe2a1:shadowcolor=black:shadowx=2:shadowy=3:alpha='clip((t-15)*3,0,1)',drawbox=x=405:y=394:w=470:h=2:c=0xeac884@0.8:t=fill:enable='gte(t,15.35)',drawtext=fontfile=$font:text='$subtitle':fontsize=32:x=(w-tw)/2:y=424:fontcolor=0xfff8e6:alpha='clip((t-15.35)*3,0,1)',fade=out:st=17.4:d=0.6" \
 -c:v libx264 -threads 3 -preset fast -crf 20 -maxrate 10M -bufsize 16M -pix_fmt yuv420p -movflags +faststart -c:a aac -b:a 192k -t 18 "build/$out.mp4"
