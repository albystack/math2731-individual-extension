# Scatter · The Geometry of Human Randomness

**Does seeing earlier taps change how people try to be random?**

Volunteers imagined raindrops landing on a square and tapped where each drop fell. I looked at how far apart the dots ended up and the order in which people placed them.

MATH2731 Computational Mathematics II · Durham University · Individual extension

## Results

**107 sessions · 856 rounds · 17,120 taps** · [Full results](summary.csv)

With earlier dots visible, the final pattern was more spread out. In both conditions, successive taps were much closer together than a random ordering of the same dots would predict.

Distances are fractions of the square’s width. The **step gap** is the recorded mean step minus its random-order expectation. A negative gap means shorter steps than expected.

| Question | Finding |
| --- | --- |
| [Did visibility affect spacing?](figures/scatter-03-spacing.pdf) | Spacing was greater with visible dots in 94 of 107 sessions. Mean spacing rose from 0.1030 to 0.1205, an increase of **17.02%**. |
| [Did tap order matter?](figures/scatter-06-global-test.pdf) | The observed mean step was 0.31213 against a random-order expectation of 0.41053. Recorded steps fell short by **9.84% of the square’s width**. |
| [Were movements consistent?](figures/scatter-07-fingerprint.pdf) | Visible and hidden step gaps had the same sign in **98 sessions**, compared with 79.05 expected under random pairing. Their correlation was **0.8746** (95% interval 0.8177 to 0.9186). |

The visible-minus-hidden difference in spacing was +0.01753 (95% interval 0.01446 to 0.02060). Mean step gaps were −0.09813 with dots visible and −0.09867 with dots hidden. The estimated difference was small (+0.00054), and the interval (−0.00859 to +0.00979) allows a change in either direction.

### Can the visible score predict the hidden score?

I held out each session in turn and predicted its average hidden gap. Lower root mean squared error (RMSE) means better predictions.

| Prediction rule | RMSE |
| --- | ---: |
| Mean hidden score of the other 106 sessions | 0.09835 |
| Linear regression fitted to those 106 sessions | 0.04832 |
| Use the visible score directly | 0.04777 |

Regression reduced RMSE by 50.87% against the training mean. The scatterplot suggested a simpler rule, [copying the visible score](figures/scatter-10-prediction.pdf). It performed similarly in this exploratory comparison. Both scores came from the same sitting. A second visit would test whether this consistency lasts.

## Reproduce the results

Only **base R** is needed (tested with R 4.6.1). Open [individual-extension.Rproj](individual-extension.Rproj) in RStudio and source [analysis.R](analysis.R), or run these commands from the repository root.

```sh
Rscript --vanilla analysis.R
Rscript --vanilla tests/checks.R
```

The first command reads the 107 [session files](results/), rebuilds [summary.csv](summary.csv) and generates all ten [figures](figures/). The separate [excluded group totals](sensitivity/excluded_totals.csv) are used only for the sensitivity check below. All simulations use fixed seeds.

The [mean gap interval and first-round comparison](R/06_robustness.R) appear in the console and in `summary.csv` automatically. The extra commands printed in the report let you repeat them separately.

The second command checks the saved results without writing files. It enumerates small examples to verify the random-order mean and variance, checks the mean gap interval and first-round comparison, and verifies the held-out predictions independently. To replay both permutation tests and the remaining bootstrap intervals, run `Rscript --vanilla tests/checks.R --full`.

The report uses **03, 06 and 07**, in that order. Figures 01–02 show locations, 04–05 illustrate individual paths and a single-round test, and 08–10 cover correlation, sensitivity and prediction.

## Experiment and analysis

The [study page](index.html) randomised the order of four visible and four hidden rounds within each session. Each round had 20 taps. Hidden rounds recorded taps without displaying the dots.

Our group project simulated height differences under a common-mean model. Here, shuffling real taps keeps the geometry fixed. Even a random ordering can give short steps if the dots are clustered.

<details>
<summary>How spacing, shuffles and intervals work</summary>

1. **Spacing.** Average the 20 nearest-neighbour distances in each round, then average the four rounds per condition. Separately, the mean distance to the nearest edge was 0.2333. In 105 of 107 sessions the session mean exceeded the uniform benchmark of 1/6.
2. **Steps.** Each pair of labelled taps has a 2/20 chance of being consecutive in a random order, even if locations coincide. The exact expected mean step is the average of the 190 pairwise distances. [The path calculations](R/03_paths.R) also give the variance for the normal curve in Figure 06.
3. **Order test.** Hold the locations fixed and independently shuffle the taps within each round. None of 9,999 simulated mean gaps was as far from zero as the observed one. Including the observation once gives a two-sided Monte Carlo p-value of 0.0001.
4. **Pairing test.** Under random pairing, the expected number of matching signs is (92 × 89 + 15 × 18) / 107. To use the magnitudes too, I shuffled hidden scores across sessions 99,999 times, keeping visible scores fixed. The two-sided p-value of 0.00001 tests Pearson’s correlation.
5. **Intervals.** Treat sessions as independent and resample whole sessions with replacement 10,000 times. This keeps all eight rounds together and preserves the pairing. The 2.5th and 97.5th percentiles give a 95% interval of **−0.11580 to −0.08068** for the overall mean gap of −0.09840. This measures sampling uncertainty across sessions. The order test measures variation from shuffling the same dots.

</details>

<details>
<summary>Recruitment, CSV format and exclusions</summary>

Volunteers recruited through WhatsApp were asked to confirm they were at least 18, use the same phone and take part once. WhatsApp showed the sender to the researcher. The public files contain no names, device IDs or timestamps. We can count sessions, but the codes cannot tell us whether anyone took part twice.

Each CSV has 160 rows. The fields are `version`, `session`, `round`, `mode`, `tap`, `x` and `y`. Coordinates run from 0 to 1 with the origin at the top left.

After inspecting the early returns, I excluded three sessions with at most three distinct locations in at least two rounds. The analysis flags new cases for review. The 107 included sessions retain 99 repeated taps across 13 sessions.

</details>

<details>
<summary>How much did repeats, exclusions and the first round affect the findings?</summary>

| Sessions | Visible minus hidden spacing | Mean step gap | Pearson’s r |
| --- | ---: | ---: | ---: |
| Primary analysis (107) | +0.01753 | −0.09840 | 0.8746 |
| [No within-round repeats](figures/scatter-09-robustness.pdf) (94) | +0.01882 | −0.10174 | 0.8755 |
| All returns including the three exclusions (110) | +0.01746 | −0.09626 | 0.8767 |

Spacing was greater with visible dots in 84 of the 94 sessions without repeats. Omitting each of the 107 included sessions in turn gave correlations from 0.8683 to 0.8852.

The mean step gap was −0.0610 in round one and −0.1037 in rounds two to eight. As an exploratory check, I dropped the first round from each session and recalculated both condition scores. Their correlation remained high at **0.8681**, compared with 0.8746 using all eight rounds.

The [pooling calculation](R/exclusions.R) uses a single row of totals for the three excluded returns. It combines the session count, sum of spacing differences, sums and squared sums of each score, and sum of their products. These totals let readers reproduce the 110-session row. The three original CSVs were removed from `results/` during review and remain in earlier Git history.

With the three excluded CSVs in a separate directory, run `Rscript --vanilla sensitivity/verify.R /path/to/excluded-directory` to check the exclusion rule, test for duplicates and compare the pooled estimates with a direct calculation from all 110 returns. If any file in `results/` meets the exclusion rule, the primary analysis still runs but the pooled estimates are withheld to prevent double counting.

</details>

## Video

The [scene plan](video/script/plan.md) and [timed narration](video/script/narration.md) accompany seven clips. The silent film runs for **4:45** at 1080p and 30 fps. Voiceover is separate.

<details>
<summary>Rebuild the film on macOS</summary>

Install R, Python, [Manim’s system dependencies](https://docs.manim.community/en/stable/installation.html) and the [Typst CLI](https://github.com/typst/typst). For a fresh checkout, run the following from the repository root.

```sh
python3 -m venv video/.venv
video/.venv/bin/python -m pip install -r video/src/requirements.txt
./video/Render.command all
```

This rebuilds every scene and creates `video/TheGeometryOfHumanRandomness.mp4`. Git ignores the temporary files in `video/.build/`. To join existing clips without updating the statistics, use `./video/Render.command film`.

Tested with Python 3.9.6, Manim 0.19.0, NumPy 2.0.2, PyAV 13.1.0 and Typst 0.15.1. If the data change, rerun the analysis and full render, then check the README, report and narration against the new summary.

</details>

## Further reading

- [Hübner (2022)](https://doi.org/10.1371/journal.pone.0276207) found shorter successive movements with visible dots in Experiment 1. That study used ten mouse clicks per condition. Scatter used twenty phone taps per round, which limits direct comparison. Here the raw step difference was +0.00537 (95% interval −0.00365 to +0.01420).
- [Clark and Evans (1954)](https://doi.org/10.2307/1931034) discuss nearest-neighbour distance as a measure of spatial pattern.
- [Phipson and Smyth (2010)](https://doi.org/10.2202/1544-6115.1585) explain the Monte Carlo p-value correction.
