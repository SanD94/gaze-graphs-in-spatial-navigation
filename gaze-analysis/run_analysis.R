#!/usr/bin/env Rscript
# Adapted from VReGTrET's raw_gaze_analysis R pipeline; see LICENSE-VReGTrET.

suppressPackageStartupMessages({
    library(dplyr)
    library(lme4)
    library(emmeans)
})

read_gaze_data <- function(path, group_levels, outcome_columns) {
    data <- readr::read_csv(path, col_types = readr::cols(
        PID = readr::col_character(),
        hitObjectColliderName = readr::col_character(),
        category = readr::col_character(),
        inside = readr::col_integer(),
        .default = readr::col_double()
    ), col_select = all_of(c("PID", "hitObjectColliderName", "category", "inside", outcome_columns)))

    if (!all(data$category %in% group_levels)) {
        stop("Expected category values in ", path, ": ", paste(group_levels, collapse = ", "))
    }
    if (!all(data$inside %in% c(0L, 1L))) {
        stop("Expected inside to be 0 (outside) or 1 (inside) in ", path)
    }

    data %>%
        mutate(
            PID = factor(PID),
            hitObjectColliderName = factor(hitObjectColliderName),
            building_location = factor(inside, levels = c(0L, 1L), labels = c("outside", "inside")),
            group = factor(category, levels = group_levels)
        )
}

run_analysis <- function(dwell_path, node_path, output_dir, group_levels, dwell_limit = Inf) {
    dwell <- read_gaze_data(dwell_path, group_levels, "median_clusterDuration")
    if (is.finite(dwell_limit)) {
        dwell <- dwell %>% filter(median_clusterDuration < dwell_limit)
    }
    node <- read_gaze_data(node_path, group_levels, "connections") %>%
        group_by(PID, group, hitObjectColliderName, building_location) %>%
        summarize(mean_connections = mean(connections), .groups = "drop") %>%
        filter(mean_connections > 0)

    dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
    fit_and_export(dwell, "median_clusterDuration", Gamma(link = "inverse"), "dwell_time", output_dir)
    fit_and_export(node, "mean_connections", poisson(link = "log"), "ndc", output_dir)
}

fit_and_export <- function(data, response, family, outcome, output_dir) {
    terms <- c(
        null = "1",
        intermediate = "building_location",
        full = "building_location + group",
        interaction = "building_location * group"
    )
    models <- lapply(terms, function(term) {
        formula <- as.formula(paste(response, "~", term, "+ (1 | PID) + (1 | hitObjectColliderName)"))
        # Store the formula itself so emmeans and diagnostics can recover the model terms.
        do.call(glmer, list(formula = formula, data = quote(data), family = family))
    })

    write_results <- function(results, name) {
        readr::write_csv(results, file.path(output_dir, paste0(outcome, "_", name, ".csv")))
    }

    write_results(purrr::imap_dfr(models, function(model, name) {
        broom.mixed::tidy(model, effects = "fixed") %>% mutate(model = name, .before = 1)
    }), "model_coefficients")

    write_results(purrr::imap_dfr(models[-1], function(model, name) {
        previous <- match(name, names(models)) - 1L
        lrt <- anova(models[[previous]], model)
        # lme4 2.0 renamed the degrees-of-freedom column from Chi Df to Df.
        df_column <- if ("Df" %in% names(lrt)) "Df" else "Chi Df"
        tibble(
            comparison = paste(names(models)[previous], "vs", name),
            chi.squared = lrt$Chisq[2],
            df = lrt[[df_column]][2],
            p.value = lrt$`Pr(>Chisq)`[2]
        )
    }), "model_comparisons")

    write_results(purrr::imap_dfr(models, function(model, name) {
        r2 <- performance::r2_nakagawa(model, null_model = models$null)
        icc <- performance::icc(model, null_model = models$null)
        tibble(
            model = name,
            AIC = AIC(.env$model),
            R2_marginal = if (is.list(r2)) unname(r2$R2_marginal) else NA_real_,
            R2_conditional = if (is.list(r2)) unname(r2$R2_conditional) else NA_real_,
            ICC_adjusted = if (is.list(icc)) unname(icc$ICC_adjusted) else NA_real_,
            ICC_conditional = if (is.list(icc)) unname(icc$ICC_conditional) else NA_real_
        )
    }), "model_diagnostics")

    for (factor_name in c("group", "building_location")) {
        emm <- emmeans(models$full, specs = factor_name, type = "response", data = data)
        write_results(as.data.frame(summary(emm)), paste0("emm_", factor_name))
        write_results(as.data.frame(summary(pairs(emm, adjust = "tukey", infer = c(TRUE, TRUE)))),
                      paste0("contrasts_", factor_name))
    }
}

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 4L || !args[1] %in% c("scotoma", "glaucoma")) {
    stop("Usage: Rscript gaze-analysis/run_analysis.R <scotoma|glaucoma> <dwell.csv> <nodes.csv> <output-dir>",
         call. = FALSE)
}

if (args[1] == "glaucoma") {
    # Use privately corrected cohort labels already present in each CSV.
    run_analysis(args[2], args[3], args[4], c("control", "glaucoma"), dwell_limit = 4)
} else {
    run_analysis(args[2], args[3], args[4], c("control", "peripheral", "central"))
}
