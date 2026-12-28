#!/bin/bash
# Renders veil.scene for the common screen shapes. Needs g++ with OpenMP, and ImageMagick. Takes about 20 seconds.
cd "$(dirname "$0")" || exit 1
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
g++ -O3 -march=native -fopenmp -Wall veil.cpp -o "$T/veil" || exit 1
for size in ${*:-1920x1080 3840x2160 3840x2400 5120x2160}; do
    "$T/veil" "${size%x*}" "${size#*x}" veil.scene "$T/$size.ppm" && magick "$T/$size.ppm" -define png:compression-level=6 "$size.png" &
    [[ $size == 3840x2160 ]] && wait      # two at a time: a big one needs about 3 GB of memory
done
wait; ls -la ./*.png
