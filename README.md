# Scatter

Do people tap differently when they can see their previous dots? Each session has eight rounds of 20 taps, four with dots visible and four with them hidden. The analysis compares dot spacing and movement patterns across the two conditions.

After reviewing the first 47 sessions, we excluded three that used at most three distinct positions in each of at least two rounds. The visible–hidden correlation was 0.8563 before exclusion and 0.8553 afterwards.

## Run the analysis

Only base R is needed. Open `individual-extension.Rproj` in RStudio and source `analysis.R`, or run this from the project folder:

```sh
Rscript analysis.R
```

The script reads the CSVs in `results/`, prints the statistics and refreshes the ten PDFs in `figures/`. To include new sessions, add their CSVs to `results/` and run it again.
