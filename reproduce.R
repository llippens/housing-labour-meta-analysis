# Run from the extracted replication directory.
library(readr)
library(dplyr)
library(tidyr)
library(purrr)
library(ggplot2)
library(ggdist)
dir.res <- file.path(getwd(), "results")
dir.create(dir.res, showWarnings = FALSE)
input <- function(name) read_csv(file.path("inputs", name), show_col_types = FALSE)
coverage <- input("coverage.csv")
bayes <- input("bayesian.csv")
uwls <- input("frequentist.csv")
selection <- input("selection.csv")
paired <- input("market-draws.csv.gz")
stopifnot(!anyDuplicated(paired[c("ground_abbr", "draw_id")]), all(is.finite(paired$Housing)),
          all(is.finite(paired$Labour)))
draws.bh <- paired %>%
  pivot_longer(c(Housing, Labour), names_to = "market", values_to = "draw") %>%
  arrange(ground_abbr, market, draw_id)
market_summary <- function(draws) {
  draws %>%
    group_by(ground_abbr, market) %>%
    summarise(estimate = median(draw), conf.low = quantile(draw, .025),
              conf.high = quantile(draw, .975), conf.low.89 = quantile(draw, .055),
              conf.high.89 = quantile(draw, .945), .groups = "drop")
}

ground_labels <- c(ren = "Race, Ethnicity", seg = "Sex, Gender", hed = "Health, Disability",
                   seo = "Sexual Orientation", wea = "Social Origin")

summary.bh <- market_summary(draws.bh)
# Figures ####
# Some Windows R sessions omit fonts installed for the current user.
if (.Platform$OS.type == "windows" &&
    !"Atkinson Hyperlegible Next" %in% systemfonts::system_fonts()$family) {
  font.dir <- file.path(Sys.getenv("LOCALAPPDATA"), "Microsoft", "Windows", "Fonts")
  font.files <- list.files(font.dir, "^AtkinsonHyperlegibleNext.*\\.(ttf|otf)$",
                           full.names = TRUE, ignore.case = TRUE)
  if (length(font.files) > 0) systemfonts::add_fonts(font.files)
}
font <- if ("Atkinson Hyperlegible Next" %in% systemfonts::system_fonts()$family) {
  "Atkinson Hyperlegible Next"
} else "Arial"
colours <- setNames(viridisLite::mako(2, begin = .25, end = .75), c("Housing", "Labour"))
ground_axis <- function(code) factor(ground_labels[code], levels = rev(ground_labels))
common_theme <-
  theme(text = element_text(family = font,
                            size = 11, colour = "black"),
        panel.grid.major = element_line(linewidth = .25, colour = "grey90"),
        panel.grid.minor = element_blank(),
        axis.text = element_text(colour = "black"),
        axis.title.x = element_text(margin = margin(t = 5, unit = "pt"),
                                    colour = "black", size = 11),
        axis.ticks = element_line(linewidth = .5, colour = "black"),
        axis.ticks.y = element_blank(),
        panel.spacing.y = unit(5, units = "pt"),
        plot.margin = margin(5, 5, 5, 5),
        legend.position = "top",
        legend.title = element_text(size = 9))

dodge <- position_dodge(width = .3)

p.bh <-
  ggplot(draws.bh,
         aes(x = draw, y = ground_axis(ground_abbr),
             colour = market, fill = market, group = market)) +
  geom_vline(xintercept = 0, colour = "grey60",
             linewidth = .5, linetype = "dashed") +
  stat_halfeye(slab_alpha = .6,
               position = dodge,
               linewidth = 0, size = 0,
               show.legend = FALSE) +
  geom_point(data = summary.bh,
             mapping = aes(x = estimate),
             shape = 23, size = 2.5, position = dodge) +
  geom_errorbar(data = summary.bh,
                mapping = aes(x = estimate,
                              xmin = conf.low, xmax = conf.high),
                linewidth = .75, width = NA, position = dodge) +
  geom_errorbar(data = summary.bh,
                mapping = aes(x = estimate,
                              xmin = conf.low.89, xmax = conf.high.89),
                linewidth = 1.5, width = NA, position = dodge) +
  coord_cartesian(xlim = c(-1, .75)) +
  scale_x_continuous(breaks = log(c(.4, .6, .8, 1, 1.4, 1.8)),
                     labels = function(x) scales::number(exp(x))) +
  labs(x = "Positive response ratio (treatment/control)", y = NULL,
       colour = "Market:", fill = "Market:") +
  scale_linewidth_manual(values = c(2.5, 7.5), guide = NULL) +
  scale_colour_manual(values = colours,
                      guide = guide_legend(reverse = TRUE),
                      aesthetics = c("colour", "fill")) +
  theme_minimal() +
  common_theme +
  theme(strip.text = element_blank())

ggsave(file.path(dir.res, "bhma_housing-labour.tiff"), p.bh, device = ragg::agg_tiff,
       width = 10, height = 10, units = "cm", dpi = 1000, compression = "lzw", bg = "white")

dr.by.market <- summary.bh %>%
  mutate(ground = factor(ground_labels[ground_abbr], levels = ground_labels)) %>%
  arrange(ground, market) %>%
  transmute(ground, ground_abbr, market, prratio_ln = estimate, dr = exp(estimate),
            dr_ci95_low = exp(conf.low), dr_ci95_high = exp(conf.high),
            dr_ci89_low = exp(conf.low.89), dr_ci89_high = exp(conf.high.89))
write_csv(dr.by.market, file.path(dir.res, "dr-by-market_bhmra.csv"))
print(dr.by.market, n = Inf)

# Paired contrasts. Positive penalty differences indicate greater discrimination in hiring.
contrasts <- paired %>%
  mutate(log_ratio = Labour - Housing) %>%
  group_by(ground_abbr) %>%
  summarise(bh_log_median = median(log_ratio), bh_log_low = quantile(log_ratio, .025),
            bh_log_high = quantile(log_ratio, .975),
            .groups = "drop")
penalty <- paired %>%
  mutate(difference = 100 * (exp(Housing) - exp(Labour))) %>%
  group_by(ground_abbr) %>%
  summarise(penalty_pp = median(difference), penalty_pp_low = quantile(difference, .025),
            penalty_pp_high = quantile(difference, .975), .groups = "drop")
write_csv(penalty, file.path(dir.res, "penalty-differences.csv"))
contrasts <- selection %>%
  left_join(contrasts, by = "ground_abbr") %>%
  mutate(bh_ratio = exp(bh_log_median), bh_ratio_low = exp(bh_log_low), bh_ratio_high = exp(bh_log_high),
         uwls_market_status = if_else(ground_abbr == "seo", "weakly identified", "reported"),
         across(c(uwls_log, uwls_log_low, uwls_log_high),
                \(x) exp(replace(x, uwls_market_status != "reported", NA_real_)),
                .names = "{sub('log', 'ratio', .col)}")) %>%
  select(ground_abbr, starts_with("bh_"), uwls_selected, starts_with("uwls_log"),
         starts_with("uwls_ratio"), uwls_market_status, everything())
write_csv(contrasts, file.path(dir.res, "market-contrasts.csv"))
format_int <- function(x) {
  if (is.na(x)) return("")
  formatC(as.integer(x), format = "d", big.mark = ",")
}

format_num <- function(x, digits = 2) {
  if (is.na(x)) return("")
  sprintf(paste0("%.", digits, "f"), x)
}

format_est <- function(est, se, p = NULL, stars = FALSE) {
  if (is.na(est) || is.na(se)) return("")
  sig <- ""
  if (isTRUE(stars) && !is.null(p) && is.finite(p)) {
    if (p < 0.001) sig <- "***"
    if (p < 0.01 && p >= 0.001) sig <- "**"
    if (p < 0.05 && p >= 0.01) sig <- "*"
  }
  sprintf("%.2f%s (%.2f)", est, sig, se)
}

format_r2 <- function(x) {
  if (is.na(x)) return("")
  if (x > 0 && x < 0.01) return("<0.01")
  if (x < 0 && round(x, 2) == 0) return(format(signif(x, 2), scientific = FALSE))
  format_num(x, 2)
}

# Export editable Word tables with Pandoc (bundled with Quarto or RStudio).
save_word_table <- function(data, title, note, filename, panels = integer(),
                            by_market = FALSE, label_width = 24) {
  tags <- htmltools::tags
  labels <- names(data)
  head_rows <- list()
  if (by_market) {
    head_rows <- list(tags$tr(tags$th(""), tags$th(colspan = 3, "Housing"),
                             tags$th(colspan = 3, "Labour")))
    labels <- sub("^(Housing|Labour) ", "", labels)
  }
  head_rows <- c(head_rows, list(tags$tr(map(labels, tags$th))))
  widths <- c(label_width, rep((100 - label_width) / (ncol(data) - 1), ncol(data) - 1))
  columns <- tags$colgroup(map(widths, function(width) {
    tags$col(style = sprintf("width: %.2f%%", width))
  }))
  rows <- map(seq_len(nrow(data)), function(i) {
    if (i %in% panels) return(tags$tr(tags$td(colspan = ncol(data), tags$strong(data[[1]][i]))))
    tags$tr(map(slice(data, i), function(value) tags$td(as.character(value))))
  })
  doc <- htmltools::tagList(tags$p(tags$strong(title)),
                            tags$table(columns, tags$thead(head_rows), tags$tbody(rows)), tags$p(note))
  source_file <- tempfile(fileext = ".html")
  on.exit(unlink(source_file))
  writeLines(enc2utf8(as.character(doc)), source_file, useBytes = TRUE)
  pandoc <- rmarkdown::find_pandoc()$dir
  if (is.null(pandoc)) {
    tools_dir <- file.path(dirname(Sys.which("quarto")), "tools")
    pandoc <- rmarkdown::find_pandoc(cache = FALSE, dir = tools_dir)$dir
  }
  stopifnot(!is.null(pandoc))
  rmarkdown::pandoc_convert(source_file, from = "html", to = "docx",
                            output = file.path(dir.res, filename), wd = dir.res,
                            options = c("--standalone"), verbose = FALSE)
}

controls_for_ground <- function(g) {
  if (g == "seg") return("D, C")
  if (g == "ren") return("D, C, G, M")
  "D, C, G"
}

grounds <- c(REN = "ren", SEG = "seg", HED = "hed", SOC = "wea", SEO = "seo")

row_a1 <- c(
  "Labour market",
  "Intercept",
  "Controls",
  "Groups",
  "N",
  "Studies",
  "Treatment groups",
  "Countries",
  "Years",
  "SD (study)",
  "SD (group)",
  "SD (country)",
  "SD (market slope)",
  "SD (year)",
  "Residual scale",
  "Bayesian R²"
)

bayesian_column <- function(code) {
  group <- bayes %>% filter(ground == code)
  value <- setNames(group$estimate, group$term)
  cell <- setNames(sprintf("%.2f (%.2f)", group$estimate, group$sd), group$term)
  components <- c("sd_study__Intercept", "sd_treatment_group__Intercept", "sd_country__Intercept",
                  "sd_country__marketLabour", "sd_year_mid_fct__Intercept", "sigma", "bayes_r2")
  counts <- c("N", "study", "treatment_group", "country", "year_mid_fct")
  unname(c(cell[c("b_marketLabour", "b_Intercept")], controls_for_ground(code),
           "S, T, Ctry, Y", map_chr(value[counts], format_int), cell[components]))
}
table_a1 <- tibble::tibble(Term = row_a1, !!!map(grounds, bayesian_column))

row_a2 <- c(
  "Panel A: Precision-effect test (PET)",
  "Labour market",
  "SE of log PRR",
  "Controls",
  "Fixed effects",
  "N",
  "Adj. R²",
  "Adj. within R²",
  "Panel B: Precision-effect estimate with standard errors (PEESE)",
  "Labour market",
  "Variance of log PRR",
  "Controls",
  "Fixed effects",
  "N",
  "Adj. R²",
  "Adj. within R²"
)

frequentist_column <- function(code) {
  panels <- map(c("PET", "PEESE"), function(spec) {
    cells <- uwls %>% filter(ground == code, model == spec)
    coef_row <- function(term_name) {
      row <- filter(cells, term == term_name)
      format_est(row$estimate, row$se, row$p, stars = TRUE)
    }
    value <- setNames(cells$estimate, cells$term)
    c("", coef_row("market"), coef_row("precision"), controls_for_ground(code),
      "T, Ctry, Y", format_int(value["N"]), format_r2(value["ar2"]), format_r2(value["within_ar2"]))
  })
  list_c(panels)
}
table_a2 <- tibble::tibble(Term = row_a2, !!!map(grounds, frequentist_column))

# Export ####
ground_note <- "REN = race, ethnicity and national origin. SEG = sex and gender. HED = health and disability. SOC = social origin. SEO = sexual orientation."
control_note <- "D = matched design, C = callback type, G = candidate gender, M = migrant generation. T = treatment group, Ctry = country, Y = midpoint year."
save_word_table(coverage, "Table 2. Coverage of the Bayesian analytical sample",
                "Effects are treatment-control contrasts. Studies and countries are counted once per market in the total row.",
                "table_2_coverage.docx", by_market = TRUE)
save_word_table(table_a1, "Table 3. Bayesian hierarchical meta-regressions of log positive response ratios",
                paste("Housing is the reference market. Entries are posterior medians with posterior standard deviations in parentheses.",
                      ground_note, control_note, "S = study. SD in a row label denotes a group-level standard deviation.",
                      "The country term includes a market slope. Country counts include the category Various where present."),
                "table_3_bhmra.docx", label_width = 18)
save_word_table(table_a2, "Table 4. Inverse-variance-weighted PET and PEESE meta-regressions",
                paste("The fitted market coefficient βᴹ is the hiring-minus-housing difference in log PRRs.",
                      "Parentheses give study- and country-clustered standard errors.",
                      "* p < .05, ** p < .01, *** p < .001.", ground_note, control_note,
                      "We selected PEESE for all five grounds because each inverse-variance-weighted mean PET prediction",
                      "at zero sampling standard error differed from zero (two-sided p < .10).",
                      "The SEO market coefficient is weakly identified and loses identification without the six Drydakis (2015) contrasts."),
                "table_4_pet_peese.docx", panels = c(1, 9))
