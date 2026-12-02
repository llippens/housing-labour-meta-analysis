# Figure 1 in the May 2026 preprints

Louise Devos†, Louis Lippens†, Stijn Baert and Pieter-Paul Verhaeghe  
† Equal contribution. [UGent working paper](https://wps-feb.ugent.be/Papers/wp_26_1143_rev.pdf) · [IZA discussion paper](https://docs.iza.org/dp18673.pdf)

Figure 1 summarises 2,928 treatment–control contrasts. Each row of `draws.csv.gz` gives the mean predicted log positive response ratio for one market, discrimination ground and posterior draw. The two markets share the observed covariate distribution for that ground. The predictions set group effects to zero.

Start R in this folder. Install the packages below if needed and run the figure script.

```r
install.packages(c("dplyr", "readr", "ggplot2", "ggdist", "viridisLite",
                   "scales", "ragg", "systemfonts"))
source("reproduce_figure.R", encoding = "UTF-8")
```

The script writes `results/bhma_housing-labour.tiff`. Install Atkinson Hyperlegible Next to reproduce the original typography. The historical plotting limits omit density values outside the displayed range. Diamonds and intervals use all draws.

The [April repository](https://github.com/llippens/housing-labour-meta-analysis/tree/c8fe4191e20698dc8cf1b342f90553cb9bde0f3d) holds the original figure. The [OSF project](https://osf.io/76fp9/) identifies the study. Figure code carries the [MIT licence](LICENSE).
