# Scatter · The Geometry of Human Randomness

**Does seeing earlier taps change how people try to be random?**

Volunteers imagined raindrops landing on a square and tapped where each drop fell. I looked at how far apart the dots ended up and the order in which people placed them.

MATH2731 Computational Mathematics II · Durham University · Individual extension

## Results

**107 sessions · 856 rounds · 17,120 taps** · [Full results](summary.csv)

| Question | Finding |
| --- | --- |
| [Did visibility affect spacing?](figures/scatter-03-spacing.pdf) | Spacing was greater in 94 sessions. The mean rose from 0.1030 to 0.1205, an increase of **17.02%**. |
| [Did tap order matter?](figures/scatter-06-global-test.pdf) | The mean step was 0.31213. Shuffling the same dots gives an expected step of 0.41053. Recorded steps were shorter by **9.84% of the square’s width**. |
| [Were movements consistent?](figures/scatter-07-fingerprint.pdf) | Visible and hidden step gaps had the same sign in 98 sessions. Their correlation was **0.8746** (95% interval 0.8177 to 0.9186). |

Distances are fractions of the square’s width. The **step gap** is the recorded mean step minus its random-order expectation. A negative gap means shorter steps than expected.

The visible-minus-hidden difference in spacing was +0.01753 (95% interval 0.01446 to 0.02060). For the step gap it was +0.00054 (−0.00859 to +0.00979). The dots were more spread out with feedback, while the change in step gap was uncertain.

### Can the visible score predict the hidden score?

I held out each session in turn and predicted its average hidden gap. Lower root mean squared error (RMSE) means better predictions.

| Prediction rule | RMSE |
| --- | ---: |
| Mean hidden score of the other 106 sessions | 0.09835 |
| Linear regression fitted to those 106 sessions | 0.04832 |
| Use the visible score directly | 0.04777 |

Regression reduced error by 50.87% against the training mean. [Copying the visible score](figures/scatter-10-prediction.pdf) worked just as well here. Both scores came from the same sitting. A second visit would test whether this consistency lasts.

## Reproduce the results

Only **base R** is needed (tested with R 4.6.1). Open [individual-extension.Rproj](individual-extension.Rproj) in RStudio and source [analysis.R](analysis.R), or run these commands from the repository root.

```sh
Rscript --vanilla analysis.R
Rscript --vanilla tests/checks.R
```

The first command reads [results/](results/) and rebuilds [summary.csv](summary.csv) and the ten [PDF figures](figures/). The second checks the saved estimates, including all three RMSEs, without changing any files. The [R scripts](R/) use fixed simulation seeds.

The report uses **03, 06 and 07**, in that order. Figures 01–02 show locations, 04–05 illustrate individual paths and a single-round test, and 08–10 cover correlation, sensitivity and prediction.

## Experiment and analysis

The [study page](index.html) randomised four visible and four hidden rounds within each session. Each round had 20 taps. In hidden rounds, earlier taps disappeared from view.

Our group project simulated height differences under a common-mean model. Here, shuffling real taps keeps the geometry fixed. Even a random ordering can give short steps if the dots are clustered.

<details>
<summary>How spacing, shuffles and intervals work</summary>

1. **Spacing.** Average the 20 nearest-neighbour distances in each round, then average the four rounds per condition.
2. **Steps.** Each pair of taps has a 2/20 chance of being consecutive in a random order. The exact expected mean step is therefore the average of the 190 pairwise distances.
3. **Shuffles.** Shuffle taps within every round 9,999 times to test the overall gap. Separately shuffle hidden scores across sessions 99,999 times to test the pairing. Counting the observed result once gives two-sided Monte Carlo p-values of 0.0001 and 0.00001 respectively.
4. **Intervals.** Resample whole sessions with replacement 10,000 times, keeping both conditions paired. Use the 2.5th and 97.5th percentiles.

</details>

<details>
<summary>Recruitment, CSV format and exclusions</summary>

Volunteers recruited through WhatsApp were asked to confirm they were at least 18, use the same phone and take part once. WhatsApp showed the sender to the researcher. The public files contain no names, device IDs or timestamps. We can count sessions, but the codes cannot tell us whether anyone took part twice.

Each CSV has 160 rows. The fields are `version`, `session`, `round`, `mode`, `tap`, `x` and `y`. Coordinates run from 0 to 1 with the origin at the top left.

After inspecting the early returns, I excluded three sessions with at most three distinct locations in at least two rounds. The analysis flags new cases for review. The 107 included sessions retain 99 repeated taps across 13 sessions. [Omitting those sessions](figures/scatter-09-robustness.pdf) gave a similar correlation of 0.8755.

</details>

## Video

The [scene plan](video/plan.md) and [timed narration](video/narration.md) accompany seven clips. The silent film runs for **4:45** at 1080p and 30 fps. Voiceover is separate.

<details>
<summary>Rebuild the film on macOS</summary>

Install R, Python, [Manim’s system dependencies](https://docs.manim.community/en/stable/installation.html) and the [Typst CLI](https://github.com/typst/typst). For a fresh checkout, run the following from the repository root.

```sh
python3 -m venv video/.venv
video/.venv/bin/python -m pip install -r video/requirements.txt
./video/Render.command all
```

This rebuilds every scene and creates `video/media/TheGeometryOfHumanRandomness.mp4`. Git ignores this generated folder. To join existing clips without updating the statistics, use `./video/Render.command film`.

Tested with Python 3.9.6, Manim 0.19.0, NumPy 2.0.2, PyAV 13.1.0 and Typst 0.15.1. If the data change, rerun the analysis and full render, then check the README, report and narration against the new summary.

</details>

## Further reading

- [Hübner (2022)](https://doi.org/10.1371/journal.pone.0276207) found shorter successive movements with visible dots in Experiment 1. In Scatter the raw step difference was +0.00537, with a 95% interval spanning zero.
- [Clark and Evans (1954)](https://doi.org/10.2307/1931034) discuss nearest-neighbour distance as a measure of spatial pattern.
- [Phipson and Smyth (2010)](https://doi.org/10.2202/1544-6115.1585) explain the Monte Carlo p-value correction.
