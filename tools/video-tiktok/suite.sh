#!/bin/bash
D=/mnt/project-files/video-tiktok/plans; mkdir -p $D; : > /tmp/log_serie.txt
~/film/r.sh taxi 1080x1920 --echelle=.5 --out=/tmp/film &
K=$!
while :; do
 for p in $(grep '^fini' /tmp/log_serie.txt | cut -d' ' -f2); do
  [ -f /tmp/film/$p.mp4 ] || { ffmpeg -v error -y -framerate 24 -i /tmp/film/$p/%04d.jpg -c:v libx264 -crf 14 -preset fast -pix_fmt yuv420p /tmp/film/$p.mp4 && cp /tmp/film/$p.mp4 $D/; }
 done
 kill -0 $K 2>/dev/null || { [ -n "$F" ] && break; F=1; }
 sleep 5
done
