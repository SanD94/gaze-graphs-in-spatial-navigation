## --------------buildingStats_correlations.R ----------------------------------------------------
#
#   script written by:  Jasmin L. Walter
#                      jawalter@uni-osnabrueck.de
#
#   Purpose
#   -------
#   • Load the per‑building summary table (`buildingStats.csv`) that contains
#     visibility percentages, absolute building height, height above ground and the
#     mean node‑degree (graph centrality) for every building in Westbrook.
#   • Compute Spearman rank‑order correlations (coefficients and p‑values) for the
#     four numeric variables.
#   • Visualise the resulting correlation matrix as a colour‑coded upper‑triangular
#     plot (with coefficient values) and export the figure to a high‑resolution PDF.
#
#   Usage
#   -----
#   1. **Adjust the configuration block** (section “adjust following variables”):
#        • `buildingStats` – full path to the CSV file that holds the building‑level
#          statistics (produced, e.g., by `buildingAnalysis_WB.m`).
#        • The `pdf()` call – set the output file name and path where you want the
#          correlation plot to be saved.
#   2. Make sure the required R packages are installed (see *Dependencies*).
#   3. Run the script in R or RStudio.  The console will show the correlation
#      coefficients and associated p‑values; the PDF file will be written to the
#      location you specified.
#
#   Inputs
#   ------
#   • `buildingStats.csv` – a table with (at minimum) the following columns:
#        - `visibilityPer`    – percentage of participants that could see the building.
#        - `absoluteHeight`   – maximal Y‑coordinate of the building mesh.
#        - `relativeHeight`   – height of the building above ground level.
#        - `meanND`           – mean node‑degree centrality across participants.
#
#   Outputs
#   -------
#   • Console output:
#        - `res$r` – Spearman rho values for all pairwise combinations.
#        - `res$P` – Two‑tailed p‑values for the corresponding correlations.
#   • `corrPlotSpearman.pdf` – colour‑coded upper‑triangular correlation matrix
#     (Helvetica font, 6 × 6 inches) saved in the same *landmark_height_visibility*
#     analysis folder (path can be changed in the `pdf()` call).
#
#   Dependencies
#   ------------
#   - R ≥ 4.0
#   - Packages (install with `install.packages()` if missing):
#        • `Hmisc`   – provides `rcorr()` for correlation coefficients & p‑values.
#        • `corrplot` – visualisation of correlation matrices.
#        • `scico`    – colour palette (`vik`) used in the plot.
#
#   License
#   -------
#   GNU General Public License v3.0 (GPL‑3.0) – see the LICENSE file in the repository.
#
###############################################################################################################################


library(Hmisc)     # correlations + p-values
library(corrplot)
library(scico)



##################### adjust following variables


buildingStats <- read.csv(".../Analysis/landmark_height_visibility/buildingStats.csv")

numeric_data <- buildingStats[, c("visibilityPer", "absoluteHeight", "relativeHeight", "meanND")]

res <- rcorr(as.matrix(numeric_data), type = "spearman")


res$r   # correlation coefficients (Spearman rho)
res$P   # p-values

cor_matrix <- cor(numeric_data, method = "spearman")

# Open a PDF device with a specific font family
pdf(".../Analysis/landmark_height_visibility/corrPlotSpearman.pdf", family = "Helvetica", width = 6, height = 6)

# Create your plot



corrplot(cor_matrix,
         method = "color",      # show coloured squares
         type = "upper",        # only upper triangle (less redundant)
         tl.col = "black",      # variable labels colour
         tl.srt = 45,           # tilt labels for readability
         addCoef.col = "black", # add correlation coefficients inside squares
         col = scico(200,palette = 'vik'),
         number.cex = 1,      # size of the numbers
         diag = FALSE,
         cl.offset = 0.5,       # shifts the color scale (increase space)
         cl.cex = 0.8,          # adjust color scale text size
         cl.ratio = 0.2)          # hide the diagonal (always 1)




# Close the device
dev.off()

