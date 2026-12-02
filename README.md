# Different market, same treatment? A global comparison of hiring and housing discrimination

Louise Devos†, Louis Lippens†, Stijn Baert and Pieter-Paul Verhaeghe  
† Equal contribution. [OSF project](https://osf.io/76fp9/)

**UGent and IZA working papers (May 2026).** To reproduce Figure 1 as it appears in the working papers, use the [May figure package](https://github.com/llippens/housing-labour-meta-analysis/tree/working-papers-2026-05).

**Expanded manuscript (December 2026).** The supplied aggregate statistics and posterior draws reproduce Figure 1, Tables 2 to 4 and the reported hiring and housing comparisons.

## Reproduce the exhibits

Start R from the replication folder. For package installation and Pandoc requirements, see [Software setup](#software-setup). Run

```r
source("reproduce.R", encoding = "UTF-8")
```

The script writes the TIFF figure, Word tables and CSV summaries to [results/](results/). Reference copies are included. The [input guide](#aggregate-inputs-and-market-comparisons) defines the variables and market comparisons.

Related projects cover [housing](https://osf.io/t7hbe/) and [hiring](https://doi.org/10.17605/OSF.IO/MGC4Y).

Code is distributed under the [MIT licence](LICENSE).

## Software setup

Install the R packages with this command in R.

```r
install.packages(c("dplyr", "purrr", "readr", "tidyr", "tibble", "ggplot2", "ggdist",
                   "ragg", "systemfonts", "scales", "viridisLite", "htmltools", "rmarkdown"))
```

The Word exporter uses Pandoc, available with Quarto or RStudio. The printed figure uses Atkinson Hyperlegible Next and falls back to Arial if the font is unavailable.

Tested with R version 4.6.2 (2026-10-29 ucrt), Pandoc 3.10, readr 2.2.0, dplyr 1.2.1, purrr 1.2.2, tidyr 1.3.2, tibble 3.3.1, ggplot2 4.0.4, ggdist 3.3.3, ragg 1.5.2, systemfonts 1.3.4, scales 1.4.0, viridisLite 0.4.3, htmltools 0.5.9, rmarkdown 2.32.

## Aggregate inputs and market comparisons

| File in `inputs/` | Unit and definitions |
|---|---|
| `market-draws.csv.gz` | Each row pairs one housing prediction with one hiring prediction from the same posterior draw. Each of the five grounds has 32,000 draws. `Housing` and `Labour` are mean predicted log positive response ratios under the same fitted covariate distribution, with group effects set to zero. `draw_id` pairs settings within a simulation. |
| `coverage.csv` | Fitted effect, study and country counts by ground and market. Total rows count unique labels within each market. The hiring country count includes the pooled “Various” category. |
| `bayesian.csv` | Each row gives one term or count for one ground. Model estimates are posterior medians. The `sd` column gives their posterior standard deviations and contains `NA` for counts. Group-level SDs measure dispersion on the log scale. |
| `frequentist.csv` | Ground, specification, term, estimate, two-way study/country-clustered standard error and p-value. For N and the two adjusted R² statistics, `se` and `p` contain `NA`. |
| `selection.csv` | Selected PET/PEESE model, hiring coefficient and 95% confidence limits (log scale), and weighted zero-SE PET prediction with its two-sided p-value. |

The codes are ren (race, ethnicity and national origin), seg (sex and gender), hed (health and disability), seo (sexual orientation) and wea (social origin, labelled SOC in the tables in the manuscript). Housing is the reference market. A positive response ratio (PRR) is the treated response rate divided by the control rate. Within each draw, exponentiating the predicted log PRR gives the geometric mean PRR. Central intervals use empirical quantiles.

`dr-by-market_bhmra.csv` reports each market’s median and 89% and 95% intervals. `market-contrasts.csv` gives hiring-to-housing PRR ratios and their log-scale counterparts. `penalty-differences.csv` subtracts the housing penalty from the hiring penalty, in percentage points, within each paired draw. A positive value means a larger hiring penalty. The sexual-orientation UWLS market coefficient is weakly identified, and its exponentiated values are omitted.
