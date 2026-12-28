#!/bin/sh
# Render the opening next to the source. Keep working files in media/.
set -eu
cd "$(dirname "$0")"
mkdir -p media/tmp
export PATH="$PWD/.venv/bin:/opt/homebrew/bin:$PATH"
export TMPDIR="$PWD/media/tmp" PYTHONDONTWRITEBYTECODE=1

python3 -m manim --disable_caching -v WARNING --media_dir "$PWD/media" \
    --fps 30 -r 1920,1080 section_01.py OpeningPuzzle
cp media/videos/section_01/1080p30/OpeningPuzzle.mp4 ./OpeningPuzzle.mp4
printf 'Saved %s/OpeningPuzzle.mp4\n' "$PWD"
