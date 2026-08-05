####################### mean_performance_models.R ##############################

# --------------------script written by Jasmin L. Walter-------------------
# -----------------------jawalter@uni-osnabrueck.de------------------------
#
#   Purpose
#   -------
#   This script performs a comprehensive set of linear‑ (and mixed‑) model
#   analyses to explain participants’ navigation performance (the *PTB* error
#   angle) from three different families of predictors:
#
#   1. **FRS questionnaire scales** – egocentric, survey and cardinal
#      components (Mean_egocentric_global, Mean_survey, Mean_cardinal).
#   2. **Gaze‑based non‑graph metrics** – number of houses viewed, proportion
#      of gazes on houses and proportion of dwell time on houses.
#   3. **Graph‑theoretic properties** – number of viewed houses (nrViewedHouses),
#      number of edges (nrEdges), density, graph diameter, hierarchy index and
#      (optionally) node‑count (nrNodes).
#
#   In addition to the “full” multiple‑regression models the script
#   - fits a participant‑only model (both ordinary‑least‑squares and mixed‑effects
#     with random intercepts) and extracts the intraclass correlation (ICC);
#   - runs all possible *single‑predictor* regressions for each predictor set;
#   - produces standard residual diagnostics (histogram, QQ‑plot, scale‑location,
#     Cook’s distance, ACF, residual‑vs‑fitted);
#   - checks multicollinearity (correlation matrix, VIF) and visualises the VIFs;
#   - computes the unique contribution of each graph property by a *drop‑one‑factor*
#     ΔR² procedure;
#   - fits a series of simple one‑predictor graph models for quick inspection.
#
#   Usage
#   -----
#   1. **Adjust the configuration block** near the top of the file:
#        • `savepath` – directory where the script should write any output files
#          (currently set to the control‑group analysis folder).
#        • `setwd(savepath)` – change the working directory accordingly.
#        • Update the absolute paths in the `read.csv()` calls if your data are
#          stored elsewhere.
#   2. Ensure that the following CSV files are present:
#        • `overview_FRS_Data.csv`
#        • `overviewGazeMeasures.csv`
#        • `overviewGraphMeasures.csv`
#        • `overviewTable_P2B_Prep_complete.csv`
#   3. Run the script in R or RStudio (R ≥ 4.0).  All model summaries and
#      diagnostics are printed to the console; diagnostic **plots are displayed
#      on screen but not saved automatically** (feel free to add `ggsave()` calls
#      if you need to store them).
#   4. Ridge regularized regression with LOOCV
#
#   Inputs
#   ------
#   | File                                            | Description                                    |
#   |-------------------------------------------------|-----------------------------------------------|
#   | `overview_FRS_Data.csv`                         | Participant‑wise FRS questionnaire scores.   |
#   | `overviewGazeMeasures.csv`                      | Gaze metrics per participant (nrViewedHouses, nrGazesOnHousesPer, dwellTimeOnHousesPer, etc.). |
#   | `overviewGraphMeasures.csv`                     | Graph metrics per participant (nrEdges, density, diameter, hierarchyIndex, …). |
#   | `overviewTable_P2B_Prep_complete.csv`           | Trial‑level performance (`RecalculatedAngle`) together with `SubjectID`. |
#
#   Outputs
#   -------
#   *Console* (standard R output):
#     - Summaries of all fitted models (lm and lmer).
#     - Variance‑component table and ICC for the random‑intercept model.
#     - Coefficients and R² values for the full and each reduced model.
#     - VIF values for the full graph‑property model.
#   *Plots* (displayed interactively, not saved by default):
#     - Histogram of residuals.
#     - Residuals vs. fitted values (with smooth).
#     - QQ‑plot of residuals.
#     - Scale‑location plot.
#     - Cook’s distance plot.
#     - ACF of residuals.
#     - Correlation heat‑map of graph metrics (uses `corrplot` + `scico` palette).
#     - Horizontal bar chart of VIFs (with a red reference line at VIF = 5).
#
#   Dependencies
#   ------------
#   - R ≥ 4.0
#   - Packages (load with `install.packages()` if missing):
#       • `ggplot2`   – general graphics
#       • `car`       – VIF calculation (`vif()`)
#       • `corrplot`  – correlation matrix visualisation
#       • `scico`     – colour palette for `corrplot`
#       • `Matrix`    – sparse matrix utilities (required by `lme4`)
#       • `lme4`      – linear mixed‑effects models
#       • `performance` – R² and ICC for mixed models (`r2_nakagawa()`)
#
#   License
#   -------
#   GNU General Public License v3.0 (GPL‑3.0) – see the LICENSE file in the
#   repository.
#
################################################################################


rm(list = ls())

# load the required package

library(ggplot2)
library(car)
library(corrplot)
library(scico)


library(Matrix)
library(lme4)
library(performance)
library(caret)
library(glmnet)

################################################################################
##################### adjust following variables

savepath <- "...\\Analysis\\P2B_controls_analysis\\"
setwd(savepath)

# load FRS overview
dataFRS <- read.csv(".../Analysis/P2B_controls_analysis/overview_FRS_Data.csv")


# load gaze measure overview
gazeMeasures <- read.csv(".../Analysis/non-graph-measures/overviewGazeMeasures.csv")
gazeMeasures$Participants <- as.factor(gazeMeasures$Participants)


# load graph measure overview
dataGraphMeasures <- read.csv(".../Analysis/P2B_controls_analysis/performance_graph_properties_analysis/overviewGraphMeasures.csv")

dataGraphMFRS <- cbind(dataGraphMeasures, dataFRS[, c(2,5,8)])
dataGraphMFRS$Participants <- as.factor(dataGraphMFRS$Participants)

# load full performance data frame
dataP2B <- read.csv(".../Analysis/P2B_controls_analysis/overviewTable_P2B_Prep_complete.csv")
dataP2B$SubjectID <- as.factor(dataP2B$SubjectID)



################################################################################
################ modeling #####################

# only subject id

# participant ID in lm

model_lm_participantID <- lm(RecalculatedAngle ~ as.factor(SubjectID), data = dataP2B)

summary(model_lm_participantID)

# participant id in lmer (random effect)

model_lmer_participantID <- lmer(RecalculatedAngle ~ 1+ (1|SubjectID), data = dataP2B)

summary(model_lmer_participantID)

r2_nakagawa(model_lmer_participantID)

# Extract variance components
vc <- as.data.frame(VarCorr(model_lmer_participantID))
vc

sigma2_participant <- vc$vcov[1]
sigma2_residual <- vc$vcov[2]

ICC <- sigma2_participant / (sigma2_participant + sigma2_residual)
ICC


#######################################
# frs data

modelFRS <- lm(meanPerformance ~ Mean_egocentric_global + Mean_survey +
                 Mean_cardinal  ,data = dataGraphMFRS)
summary(modelFRS)


# individual regressions

modelFRS2 <- lm(meanPerformance ~ Mean_egocentric_global ,data = dataGraphMFRS)
summary(modelFRS2)


modelFRS3 <- lm(meanPerformance ~ Mean_survey ,data = dataGraphMFRS)
summary(modelFRS3)


modelFRS4 <- lm(meanPerformance ~ Mean_cardinal,data = dataGraphMFRS)
summary(modelFRS4)



################################################################################
# general gaze metric modeling


fullModelGazes <- lm(meanPerformance ~ nrViewedHouses + nrGazesOnHousesPer + dwellTimeOnHousesPer,
                     data =  gazeMeasures)

summary(fullModelGazes)

# individual regressions of gaze metrics
modelGaze1 <- lm(meanPerformance ~ nrViewedHouses,data = gazeMeasures)
summary(modelGaze1)

modelGaze2 <- lm(meanPerformance ~ nrGazesOnHousesPer, data = gazeMeasures)
summary(modelGaze2)


modelGaze3 <- lm(meanPerformance ~ dwellTimeOnHousesPer,data = gazeMeasures)
summary(modelGaze3)




#########################################
# general graph properties

modelGraphM_full <- lm(meanPerformance ~ nrViewedHouses + nrEdges + density + diameter +
                       hierarchyIndex,data = dataGraphMFRS)
summary(modelGraphM_full)




# -----------------
# residual plots

hist(resid(modelGraphM_full))

# check for normality of residuals
ggplot(data.frame(residuals = residuals(modelGraphM_full), fitted = fitted(modelGraphM_full)), aes(x = fitted, y = residuals)) +
  geom_point() +
  geom_smooth() +
  ggtitle("Residuals vs Fitted") +
  xlab("Fitted Values") +
  ylab("Residuals")

# check for outliers
qqnorm(resid(modelGraphM_full))
qqline(resid(modelGraphM_full))

# create scale-location plot of residuals
plot(fitted(modelGraphM_full), sqrt(abs(resid(modelGraphM_full))))

# create Cook's distance plot
plot(cooks.distance(modelGraphM_full))


# check for homoscedasticity
ggplot(data.frame(residuals = residuals(modelGraphM_full), fitted = fitted(modelGraphM_full)), aes(x = fitted, y = residuals)) +
  geom_point() +
  ggtitle("Residuals vs Fitted") +
  xlab("Fitted Values") +
  ylab("Residuals") +
  scale_y_continuous(limits = c(-3, 3)) +
  geom_hline(yintercept = 0, color = "red") +
  geom_smooth(se = FALSE)

# check for linearity
ggplot(data.frame(y = dataGraphMFRS$meanPerformance, fitted = fitted(modelGraphM_full)), aes(x = fitted, y = y)) +
  geom_point() +
  geom_smooth() +
  ggtitle("Actual vs Fitted") +
  xlab("Fitted Values") +
  ylab("Actual Values")

# check for independence
acf(residuals(modelGraphM_full))


### ------------ 
# check for multicollinearity


dataCopy <- dataGraphMFRS          # (or whatever your object is called)
names(dataCopy)[4] <- "nrNodes"
print(names(dataCopy)[4])


cor_matrix <- cor(dataCopy[, c("nrNodes", "nrEdges", "density", "diameter", "hierarchyIndex")])
print(cor_matrix)
# Basic heat‑map -------------------------------------------------------------
corrplot(cor_matrix,
         method = "color",      # show coloured squares
         type = "upper",        # only upper triangle (less redundant)
         tl.col = "black",      # variable labels colour
         tl.srt = 45,           # tilt labels for readability
         addCoef.col = "black", # add correlation coefficients inside squares
         col = scico(200,palette = 'vik'),
         number.cex = 0.8,      # size of the numbers
         diag = FALSE)          # hide the diagonal (always 1)


#col = colorRampPalette(c("aquablue","white","red"))(200),

vif(modelGraphM_full)

#create vector of VIF values
vif_values <- vif(modelGraphM_full)
print(vif_values)

#create horizontal bar chart to display each VIF value
barplot(vif_values, main = "VIF Values", horiz = TRUE, col = "steelblue")

#add vertical line at 5
abline(v = 5, lwd = 3, lty = 2)

###------------------------------------

# simple models

modelNo <- lm(meanPerformance ~ nrViewedHouses, data = dataGraphMFRS)
summary(modelNo)

modelE <- lm(meanPerformance ~ nrEdges, data = dataGraphMFRS)
summary(modelE)

modelDe <- lm(meanPerformance ~ density,data = dataGraphMFRS)
summary(modelDe)

modelDi <- lm(meanPerformance ~ diameter, data = dataGraphMFRS)
summary(modelDi)

modelH <- lm(meanPerformance ~ hierarchyIndex, data = dataGraphMFRS)
summary(modelH)


#####---------------------------------------------
# uniquely explained variances.... remove fixed effects 1 by 1
fullR2 <- summary(modelGraphM_full)[["r.squared"]]

# remove viewed buildings/nodes
modelGGraph2 <- lm(meanPerformance ~ nrEdges + density + 
                     diameter + hierarchyIndex ,data = dataGraphMFRS)
summary(modelGGraph2)

fullR2 - summary(modelGGraph2)[["r.squared"]]

# remove edges
modelGGraph3 <- lm(meanPerformance ~ nrViewedHouses + density + 
                     diameter + hierarchyIndex ,data = dataGraphMFRS)
summary(modelGGraph3)

fullR2 - summary(modelGGraph3)[["r.squared"]]

# remove density

modelGGraph4 <- lm(meanPerformance ~ nrViewedHouses + nrEdges + 
                     diameter + hierarchyIndex ,data = dataGraphMFRS)
summary(modelGGraph4)

fullR2 - summary(modelGGraph4)[["r.squared"]]


# remove diameter
modelGGraph5 <- lm(meanPerformance ~ nrViewedHouses + nrEdges + density + 
                     hierarchyIndex ,data = dataGraphMFRS)
summary(modelGGraph5)

fullR2 - summary(modelGGraph5)[["r.squared"]]


# remove hierarchy index
modelGGraph6 <- lm(meanPerformance ~ nrViewedHouses + nrEdges + density + diameter,data = dataGraphMFRS)
summary(modelGGraph6)

fullR2 - summary(modelGGraph6)[["r.squared"]]



#####################################################


# do ridge regularized regression with LOOCV


x <- model.matrix(
  meanPerformance ~ nrViewedHouses + nrEdges + density + diameter +
  hierarchyIndex,
  data = dataGraphMFRS
)[, -1]

y <- dataGraphMFRS$meanPerformance

set.seed(123)



cv_ridge <- cv.glmnet(
  x,
  y,
  alpha = 0,                    # Ridge regression
  nfolds = nrow(x),            # LOOCV
  standardize = TRUE,
  keep = TRUE,
  grouped = FALSE
)



plot(cv_ridge)


cv_ridge$lambda.min

coef(cv_ridge, s = "lambda.min")


pred <- predict(cv_ridge,
                newx = x,
                s = "lambda.min")
R2 <- 1 - sum((y - pred)^2) /
  sum((y - mean(y))^2)

R2

pred_cv <- cv_ridge$fit.preval[, which(cv_ridge$lambda == cv_ridge$lambda.min)]

R2_cv <- 1 - sum((y - pred_cv)^2) /
  sum((y - mean(y))^2)

R2_cv


RMSE_cv <- sqrt(mean((y - pred_cv)^2))

RMSE_cv



