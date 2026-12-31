#!/bin/bash
# Montage : plans dans l'ordre, textes, sons, carte de fin. Total 40 s.
set -e
F=/home/user/ville-vivante/prototypes/ville_3d/interface/polices; S=/home/user/ville-vivante/prototypes/ville_3d/sons/fichiers
W=/tmp/mont; mkdir -p $W; cd $W; OUT=$1
PL=(avenue marche vendeuse maya jeu taxi boutique pluie maquis braise)
TX=("Un jeu vidéo|à Douala ? On le fait." "Le marché|d'Akwa" "Robes et|friperie" "Tu vis Douala|à travers Maya" "Explore, parle,|choisis ton chemin" "Taxis jaunes|et motos-taxis" "Entre dans|les boutiques" "Après l'averse,|la nuit tombe" "Le soir, le maquis|s'allume" "Poisson braisé,|plantain...")
: > l.txt; t=0; : > temps.txt
for i in ${!PL[@]}; do p=${PL[$i]}; f=/tmp/film/$p.mp4; [ -f $f ] || continue
 d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 $f)
 IFS='|' read -r a b <<< "${TX[$i]}"; printf "%s" "$a" > a$i; printf "%s" "$b" > b$i
 v="unsharp=5:5:0.5,eq=contrast=1.03"
 if [ -n "$a" ]; then
  al="alpha='min(1,max(0,(t-0.15)*4))*min(1,max(0,($d-t-0.05)*5))'"
  st="fontfile=/root/film/Ojuju-gras.ttf:fontsize=92:fontcolor=white:borderw=4:bordercolor=black@0.75:shadowx=0:shadowy=5:shadowcolor=black@0.5:x=(w-tw)/2"
  v="$v,drawtext=textfile=a$i:$st:y=330:$al,drawtext=textfile=b$i:$st:y=435:$al"
 fi
 ffmpeg -v error -y -i $f -vf "$v,format=yuv420p" -r 24 -c:v libx264 -crf 15 -preset fast p$i.mp4
 echo "file p$i.mp4" >> l.txt; echo "$p $t $d" >> temps.txt; t=$(python3 -c "print($t+$d)")
done
# Carte de fin sur la dernière image de l'avenue, floutée.
C=$(python3 -c "print(40-$t)")
ffmpeg -v error -y -sseof -0.2 -i /tmp/film/avenue.mp4 -frames:v 1 -update 1 fin.png
T="fontfile=/root/film/Ojuju-gras.ttf:fontcolor=white:x=(w-tw)/2"; N="fontfile=$F/NotoSans.ttf:fontcolor=white:x=(w-tw)/2"
ffmpeg -v error -y -loop 1 -framerate 24 -t $C -i fin.png -vf "gblur=22,eq=brightness=-.22,drawtext=text='VILLE VIVANTE':$T:fontsize=140:y=760,drawtext=text='Douala, Cameroun':$T:fontsize=72:fontcolor=#f4cd63:y=930,drawtext=text='Jeu en développement':$N:fontsize=46:y=1070,drawtext=text='Dis-nous quel quartier tu veux voir après Akwa':$N:fontsize=38:y=1150,fade=in:0:8,format=yuv420p" -c:v libx264 -crf 15 -preset fast fin.mp4
echo "file fin.mp4" >> l.txt; echo "fin $t $C" >> temps.txt; cat temps.txt
q() { awk -v p=$1 -v k=$2 '$1==p{print $k}' temps.txt; }
P0=$(q pluie 2); P0=${P0:-90}; M0=$(q maquis 2); M0=${M0:-90}; X0=$(q taxi 2); X0=${X0:-90}; FI=$(q fin 2)
python3 ~/film/musique.py mus.wav 40 $(python3 -c "print(f'{$P0}-{$P0+4}')")
ms() { python3 -c "print(int(float($1)*1000))"; }
ffmpeg -v error -y -f concat -i l.txt -i mus.wav -stream_loop -1 -i $S/marche.ogg -stream_loop -1 -i $S/ville.ogg -stream_loop -1 -i $S/grenouilles.ogg -stream_loop -1 -i $S/foule.ogg -i $S/klaxon_1.ogg -i $S/moto_passage.ogg -i $S/tonnerre_1.ogg -filter_complex "
[0:v]drawtext=text='Aperçu du rendu visé · jeu en développement':fontfile=$F/NotoSans.ttf:fontsize=34:fontcolor=white@0.92:box=1:boxcolor=black@0.45:boxborderw=12:x=(w-tw)/2:y=215:enable='lt(t,$FI)'[v];
[1:a]volume=0.62[m];[2:a]aresample=44100,aformat=channel_layouts=stereo,atrim=0:$P0,volume=0.55,afade=out:st=$(python3 -c "print(max(0,$P0-.5))"):d=0.5[a];
[3:a]aresample=44100,aformat=channel_layouts=stereo,atrim=0:$P0,volume=0.45,afade=out:st=$(python3 -c "print(max(0,$P0-.5))"):d=0.5[b];
[4:a]aresample=44100,aformat=channel_layouts=stereo,atrim=0:5,afade=in:d=0.3,afade=out:st=4.3:d=0.7,volume=0.9,adelay=$(ms $P0):all=1[c];
[5:a]aresample=44100,aformat=channel_layouts=stereo,atrim=0:9,afade=in:d=0.5,afade=out:st=7.5:d=1.5,volume=0.7,adelay=$(ms $M0):all=1[d];
[6:a]aresample=44100,aformat=channel_layouts=stereo,volume=0.35,adelay=1200:all=1[e];
[7:a]aresample=44100,aformat=channel_layouts=stereo,volume=0.6,adelay=$(ms $X0):all=1[f];
[8:a]aresample=44100,aformat=channel_layouts=stereo,volume=0.5,adelay=$(ms $P0):all=1[g];
[m][a][b][c][d][e][f][g]amix=inputs=8:normalize=0:duration=longest,atrim=0:40,afade=out:st=39:d=1,loudnorm=I=-14:TP=-1.5:LRA=9,aresample=48000[s]" -map "[v]" -map "[s]" -t 40 -c:v libx264 -crf 18 -preset slow -maxrate 9M -bufsize 18M -profile:v high -pix_fmt yuv420p -r 24 -c:a aac -b:a 192k -movflags +faststart "$OUT"
ffprobe -v error -show_entries stream=codec_name,width,height,duration -of csv=p=0 "$OUT"; ls -la "$OUT"
