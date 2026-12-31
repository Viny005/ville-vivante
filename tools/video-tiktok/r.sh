#!/bin/bash
# r.sh plan resolution options...
PL=$1; p=serie; r=$2; shift 2
export XDG_DATA_HOME=/tmp/x_$p; mkdir -p $XDG_DATA_HOME; [ -d /tmp/x0/godot ] && cp -rn /tmp/x0/godot $XDG_DATA_HOME/ 2>/dev/null
cd /home/user/ville-vivante/prototypes/ville_3d
xvfb-run -a -s "-screen 0 1200x2000x24" ~/outils/Godot_v4.8-stable_linux.x86_64 --fixed-fps 24 --audio-driver Dummy --rendering-driver vulkan --resolution $r --path . --script ~/film/film.gd -- --verify --plans=$PL "$@" > /tmp/log_$p.txt 2>&1
echo "$p $? $(date +%T)" >> /tmp/film_fini.txt
