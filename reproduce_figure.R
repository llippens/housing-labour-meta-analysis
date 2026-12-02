# Read the historical market-level predictions ####
library(dplyr)
library(readr)
library(ggplot2)
library(ggdist)

grounds <- c("ren", "seg", "hed", "seo", "wea")
labels <- c("Race, Ethnicity", "Sex, Gender", "Health, Disability",
            "Sexual Orientation", "Social Origin")
market_draws <- read_csv("draws.csv.gz", show_col_types = FALSE) %>%
  mutate(ground = factor(ground_abbr, levels = rev(grounds), labels = rev(labels)))
market_summary <- market_draws %>%
  group_by(ground, scenario) %>%
  summarise(estimate = median(draw),
            conf.low = quantile(draw, .025), conf.high = quantile(draw, .975),
            conf.low.89 = quantile(draw, .055), conf.high.89 = quantile(draw, .945),
            .groups = "drop")

# Historical figure settings ####
# Some Windows R sessions omit fonts installed for the current user.
if (.Platform$OS.type == "windows" &&
    !"Atkinson Hyperlegible Next" %in% systemfonts::system_fonts()$family) {
  font.dir <- file.path(Sys.getenv("LOCALAPPDATA"), "Microsoft", "Windows", "Fonts")
  font.files <- list.files(font.dir, "^AtkinsonHyperlegibleNext.*\\.(ttf|otf)$",
                           full.names = TRUE, ignore.case = TRUE)
  if (length(font.files) > 0) systemfonts::add_fonts(font.files)
}

colorscale <- viridisLite::mako(2, begin = .25, end = .75)
family <- "Atkinson Hyperlegible Next"

common_theme <-
  theme(text = element_text(family = family,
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

# Marginal effects ####
dodge <- position_dodge(width = .3)

p <-
  ggplot(market_draws,
         aes(x = draw, y = ground,
             colour = scenario, fill = scenario, group = scenario)) +
  geom_vline(xintercept = 0, colour = "grey60",
             linewidth = .5, linetype = "dashed") +
  stat_halfeye(slab_alpha = .6,
               position = dodge,
               linewidth = 0, size = 0,
               show.legend = FALSE) +
  geom_point(data = market_summary,
             mapping = aes(x = estimate),
             shape = 23, size = 2.5, position = dodge) +
  geom_errorbar(data = market_summary,
                mapping = aes(x = estimate,
                              xmin = conf.low, xmax = conf.high),
                linewidth = .75, width = NA, position = dodge) +
  geom_errorbar(data = market_summary,
                mapping = aes(x = estimate,
                              xmin = conf.low.89, xmax = conf.high.89),
                linewidth = 1.5, width = NA, position = dodge) +
  scale_x_continuous(limits = c(-1, .75), oob = scales::censor,
                     breaks = log(c(.4, .6, .8, 1, 1.4, 1.8)),
                     labels = function(x) scales::number(exp(x))) +
  labs(x = "Positive response ratio (treatment/control)", y = NULL,
       colour = "Market:", fill = "Market:") +
  scale_linewidth_manual(values = c(2.5, 7.5), guide = NULL) +
  scale_colour_manual(values = colorscale,
                      guide = guide_legend(reverse = TRUE),
                      aesthetics = c("colour", "fill")) +
  theme_minimal() +
  common_theme +
  theme(strip.text = element_blank())
dir.create("results", showWarnings = FALSE)
ggsave("results/bhma_housing-labour.tiff", plot = p, device = ragg::agg_tiff,
       width = 10, height = 10, units = "cm", dpi = 1000, compression = "lzw", bg = "white")
