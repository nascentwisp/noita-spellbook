#!/bin/sh
# Makes one of the README's GIFs from a screen recording of the game at 3840x2160.
#
#   sh dev/make_gif.sh <recording> <name> [rows] [from] [to]
#   sh dev/make_gif.sh "C:/Users/me/Videos/take.mp4" contents
#   sh dev/make_gif.sh take.mp4 options 1836          # a taller part: the panel's options shown
#   sh dev/make_gif.sh take.mp4 panel 1500 1.5 12     # only from 1.5 to 12 seconds
#
# It writes docs/media/<name>.gif. Needs ffmpeg.
#
# The GIF is the recording's top-left part, 3180 wide (the inventory and the SPELLBOOK panel,
# without the column of health bars) and <rows> tall (1500 unless given: the panel at its usual
# size with its options hidden; 1836 with them shown), at a third of its size: each of the
# interface's pixels is 6 wide in the recording and 2 in the GIF, so they stay sharp. 15 frames
# a second, its 256 colours picked from the recording, and no dithering (the interface has few
# colours; dots in the dark background would only make the file larger).
set -e
if [ $# -lt 2 ]; then
	sed -n '2,7p' "$0"
	exit 1
fi
recording=$1
name=$2
rows=${3:-1500}
from=${4:-}
to=${5:-}
if [ $((rows % 3)) -ne 0 ]; then
	echo "rows must be a multiple of 3 (the GIF is a third of the recording's size): $rows"
	exit 1
fi
size=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0:s=x "$recording")
if [ "$size" != "3840x2160" ]; then
	echo "the recording is $size, not 3840x2160"
	exit 1
fi
cd "$(dirname "$0")/.."
out="docs/media/$name.gif"
cut=""
[ -n "$from" ] && cut="$cut -ss $from"
[ -n "$to" ] && cut="$cut -to $to"
frames="crop=3180:$rows:0:0,scale=1060:$((rows / 3)):flags=area,fps=15"
palette=$(mktemp --suffix=.png)
# shellcheck disable=SC2086
ffmpeg -v error -y $cut -i "$recording" -vf "$frames,palettegen=max_colors=256:stats_mode=diff" "$palette"
# shellcheck disable=SC2086
ffmpeg -v error -y $cut -i "$recording" -i "$palette" \
	-lavfi "$frames[x];[x][1:v]paletteuse=dither=none:diff_mode=rectangle" "$out"
rm -f "$palette"
echo "wrote $out: $(ffprobe -v error -show_entries stream=width,height,nb_frames -of csv=p=0:s=x "$out") (width x height x frames), $(($(wc -c < "$out") / 1024)) KB"
