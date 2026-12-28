#!/bin/sh
# Double-click to render all sections, or run ./Render.command 4 for the expected step.
set -eu
cd "$(dirname "$0")"
mkdir -p media/tmp
export PATH="$PWD/.venv/bin:/opt/homebrew/bin:$PATH"
export TMPDIR="$PWD/media/tmp" PYTHONDONTWRITEBYTECODE=1

render_section() {
    source_file="$1"
    scene="$2"
    python3 -m manim --disable_caching -v WARNING --media_dir "$PWD/media" \
        --fps 30 -r 1920,1080 "$source_file.py" "$scene"
    cp "media/videos/$source_file/1080p30/$scene.mp4" "./$scene.mp4"
    printf 'Saved %s/%s.mp4\n' "$PWD" "$scene"
}

case "${1:-all}" in
    1) render_section section_01 OpeningPuzzle ;;
    2) render_section section_02 ScatterExperiment ;;
    3) render_section section_03 DotSpacing ;;
    4) render_section section_04 ExpectedStep ;;
    all)
        render_section section_01 OpeningPuzzle
        render_section section_02 ScatterExperiment
        render_section section_03 DotSpacing
        render_section section_04 ExpectedStep
        ;;
    *) echo "Usage: ./Render.command [1|2|3|4|all]" >&2; exit 1 ;;
esac
