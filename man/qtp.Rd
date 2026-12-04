\name{qtp_score}
\alias{qtp_score}
\alias{qtp_periods}
\title{Score a quantitative commitment and summarize period contributions}
\description{Compare a supplied quantitative commitment with zero using a normal sampling model.}
\usage{
qtp_score(estimate, se, delta, delta_se = NA_real_, alpha = .05, beta = .05)
qtp_periods(year, score)
}
\arguments{
\item{estimate}{Observed estimates on a common additive scale.}
\item{se}{Positive sampling standard errors on the estimate scale.}
\item{delta}{Fixed predictions on the same scale.}
\item{delta_se}{Prior standard deviation. Zero uses a point prior. Missing values leave Bayesian results missing.}
\item{alpha,beta}{Wald error parameters defining the decision bounds.}
\item{year}{Aligned vector of integer publication years.}
\item{score}{Aligned vector of scores from one scoring convention.}
}
\value{Scoring returns a data frame with log likelihood ratios, positive and signed thresholded HQ, log Bayes factors, variance-scaled counterparts and prediction errors. Period summaries return counts, totals, means and cumulative totals.}
\details{Supply one value per estimate or scalar se, delta and delta_se. Missing inputs propagate to affected outputs. Period totals use available rows and show their count. Entirely missing periods return NA. Years absent from the input are omitted. Prior predictive independence requires a separate anchor and evaluation sample. A variance-scaled Bayes factor on the log scale is a descriptive score.}
\examples{
s <- qtp_score(c(.3, 0, .15), .05, .3, .04)
qtp_periods(c(2020, 2021, 2021), s$signed_scaled)
}
