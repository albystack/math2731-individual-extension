# Scatter · The Geometry of Human Randomness

MATH2731 Computational Mathematics II · Durham University

[Video (4:45, silent)](video/TheGeometryOfHumanRandomness.mp4) · [Narration](video/script/narration.md) · [Clips](video/script/plan.md) · [Data](results/) · [Results](summary.csv)

**Does seeing earlier taps change how people try to be random?**

Volunteers tapped a square to mimic random rainfall. Each session mixed four rounds with earlier dots visible and four with them hidden.

**107 sessions · 856 rounds · 17,120 taps**

## Findings

| Measure | Result |
| --- | --- |
| [Spacing](figures/scatter-03-spacing.pdf) | With dots visible, mean nearest-neighbour distance rose **17.02%**. |
| [Tap order](figures/scatter-06-global-test.pdf) | The mean step was **0.312** square widths versus **0.411** for the same dots in random order. |
| [Consistency](figures/scatter-07-fingerprint.pdf) | The gap between observed and expected step length correlated strongly across conditions (**r = 0.875**). |

## Reproduce the analysis

Run from the repository root with base R (tested on 4.6.1).

```sh
Rscript --vanilla analysis.R
Rscript --vanilla tests/checks.R
```

These commands rebuild [summary.csv](summary.csv) and [all ten figures](figures/), then check the results. Add `--full` to the second command to replay the simulations.

<details>
<summary>Data and exclusions</summary>

[Scatter](index.html) randomised round order and recorded 20 taps per round. After reviewing early returns, I excluded three sessions where at least two rounds used three or fewer locations. The [sensitivity check](R/exclusions.R) uses [pooled totals](sensitivity/excluded_totals.csv) to include all 110 sessions.

</details>

<details>
<summary>Rebuild the video on macOS</summary>

Requires R, Python, [Manim’s dependencies](https://docs.manim.community/en/stable/installation.html) and [Typst](https://github.com/typst/typst).

```sh
python3 -m venv video/.venv
video/.venv/bin/python -m pip install -r video/src/requirements.txt
./video/Render.command all
```

Use `./video/Render.command film` to join the existing clips without rendering them again.

</details>
