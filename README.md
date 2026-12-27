# The Geometry of Human Randomness

This repository contains everything (bar the overleaf report) of my Individual Extension of MATH2731 Computational Mathematics. It includes the code for the video, the analysis, the website data gathering, and more. The underlying thesis is do people tap differently when they can see their previous dots? Each session has eight rounds of 20 taps, four with dots visible and four with them hidden. The analysis compares dot spacing and movement patterns across the two conditions.

## Run the analysis

Only base R is needed. Open `individual-extension.Rproj` in RStudio and source `analysis.R`, or run this from the project folder:

```sh
Rscript analysis.R
```

The script reads the CSVs in `results/`, prints the statistics and refreshes the ten PDFs in `figures/`. To include new sessions, add their CSVs to `results/` and run it again.
