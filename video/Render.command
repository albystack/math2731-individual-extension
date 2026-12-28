#!/bin/sh
# Double-click to render all sections, or run ./Render.command 6 for prediction.
set -eu
cd "$(dirname "$0")"
mkdir -p media/tmp
export PATH="$PWD/.venv/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
export TMPDIR="$PWD/media/tmp" PYTHONDONTWRITEBYTECODE=1

render_section() {
    source_file="$1"
    scene="$2"
    python3 -m manim --disable_caching -v WARNING --media_dir "$PWD/media" \
        --fps 30 -r 1920,1080 "$source_file.py" "$scene"
    cp "media/videos/$source_file/1080p30/$scene.mp4" "./$scene.mp4"
    printf 'Saved %s/%s.mp4\n' "$PWD" "$scene"
}

render_test() {
    # A relative temp path also works when the iCloud folder contains spaces.
    (cd .. && TMPDIR=video/media/tmp Rscript --vanilla video/section_05.R)
    render_section section_05 PermutationTest
}

render_prediction() {
    (cd .. && TMPDIR=video/media/tmp Rscript --vanilla video/section_06.R)
    render_section section_06 PredictingMovement
}

case "${1:-all}" in
    1) render_section section_01 OpeningPuzzle ;;
    2) render_section section_02 ScatterExperiment ;;
    3) render_section section_03 DotSpacing ;;
    4) render_section section_04 ExpectedStep ;;
    5) render_test ;;
    6) render_prediction ;;
    all)
        render_section section_01 OpeningPuzzle
        render_section section_02 ScatterExperiment
        render_section section_03 DotSpacing
        render_section section_04 ExpectedStep
        render_test
        render_prediction
        ;;
    *) echo "Usage: ./Render.command [1|2|3|4|5|6|all]" >&2; exit 1 ;;
esac
