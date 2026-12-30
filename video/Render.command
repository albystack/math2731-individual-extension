#!/bin/sh
# Double-click to render all sections and the film, or run ./Render.command 7 for the reveal.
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

render_spacing() {
    (cd .. && TMPDIR=video/media/tmp Rscript --vanilla video/section_03.R)
    render_section section_03 DotSpacing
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
    3) render_spacing ;;
    4) render_section section_04 ExpectedStep ;;
    5) render_test ;;
    6) render_prediction ;;
    7) render_section section_07 TheReveal ;;
    film) python3 assemble.py ;;
    all)
        render_section section_01 OpeningPuzzle
        render_section section_02 ScatterExperiment
        render_spacing
        render_section section_04 ExpectedStep
        render_test
        render_prediction
        render_section section_07 TheReveal
        python3 assemble.py
        ;;
    *) echo "Usage: ./Render.command [1|2|3|4|5|6|7|film|all]" >&2; exit 1 ;;
esac
