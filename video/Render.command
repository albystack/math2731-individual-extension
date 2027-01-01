#!/bin/sh
# Double-click to render everything, or run ./Render.command film to join existing clips.
set -eu
cd "$(dirname "$0")"
export PATH="$PWD/.venv/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
export PYTHONDONTWRITEBYTECODE=1

render_section() {
    number="$1"
    scene="$2"
    source_file="section_$number"
    mkdir -p .build/tmp clips
    export TMPDIR="$PWD/.build/tmp"

    # Sections 03, 05 and 06 use data prepared by R from the repository root.
    if [ -f "src/$source_file.R" ]; then
        (cd .. && TMPDIR=video/.build/tmp Rscript --vanilla "video/src/$source_file.R")
    fi
    python3 -m manim --disable_caching -v WARNING --media_dir "$PWD/.build" \
        --fps 30 -r 1920,1080 "src/$source_file.py" "$scene"
    cp ".build/videos/$source_file/1080p30/$scene.mp4" "clips/$number-$scene.mp4"
    printf 'Saved %s/clips/%s-%s.mp4\n' "$PWD" "$number" "$scene"
}

render_one() {
    case "$1" in
        1) render_section 01 OpeningPuzzle ;;
        2) render_section 02 ScatterExperiment ;;
        3) render_section 03 DotSpacing ;;
        4) render_section 04 ExpectedStep ;;
        5) render_section 05 PermutationTest ;;
        6) render_section 06 PredictingMovement ;;
        7) render_section 07 TheReveal ;;
    esac
}

case "${1:-all}" in
    [1-7]) render_one "$1" ;;
    film) python3 src/assemble.py ;;
    all)
        for section in 1 2 3 4 5 6 7; do
            render_one "$section"
        done
        python3 src/assemble.py
        ;;
    *) echo "Usage: ./Render.command [1|2|3|4|5|6|7|film|all]" >&2; exit 1 ;;
esac
