\name{qtp}
\alias{qtp}
\alias{qtp_prepare}
\alias{qtp_founders}
\alias{hq_original}
\alias{hq_signed}
\alias{hq_bayes}
\alias{qtp_calibration}
\alias{qtp_aggregate}
\alias{qtp_trajectory}
\alias{qtp_sensitivity}
\alias{qtp_diagnostics}
\alias{qtp_simulate}
\alias{diagnostics}
\alias{sensitivity}
\alias{summary.qtp_fit}
\alias{plot.qtp_fit}
\title{Evaluate a research program with explicit anchor and inclusion rules}
\section{Origin of the commitment}{Use anchor_type = theory_derived when a formal model implies the quantitative value, prospective_empirical for an empirical benchmark fixed before evaluation, or historical for a retrospective benchmark. Supplied values of unknown origin are unspecified. Record anchor_id, anchor_year, theory_version and anchor_rationale with the data. Earliest-year selection always constructs a historical benchmark. Summary tables show the origins represented in the group.}
\description{Score quantitative commitments, examine calibration and dependence, and summarize a program or relation over time.}
\usage{
qtp(data, relation = relation, year = year, effect = "estimate", se = se,
    founder = c("earliest", "provided"), exclude_founders = TRUE,
    framework = c("both", "frequentist", "bayes"), alpha=.05, beta=.05)
qtp_prepare(data, relation = "relation", year = "year", effect = "estimate",
            se = "se", source = "source_id")
qtp_founders(data, founder = c("earliest", "provided"))
hq_original(estimate, se, delta, alpha=.05, beta=.05)
hq_signed(estimate, se, delta, alpha=.05, beta=.05)
hq_bayes(estimate, se, delta, delta_se)
qtp_calibration(estimate, delta)
qtp_aggregate(fit, by = c("program","relation","year"))
qtp_trajectory(fit, score = if (fit$framework=="bayes") "bf_scaled" else "signed_scaled")
qtp_diagnostics(fit)
diagnostics(fit)
qtp_sensitivity(fit, thresholds = c(.01,.05,.10))
sensitivity(fit, ...)
qtp_simulate(years=2000:2009, delta=.3, se=.08, drift=0)
\method{summary}{qtp_fit}(object, ...)
\method{plot}{qtp_fit}(x, y, type=c("trajectory","calibration"), ...)
}
\arguments{
\item{data}{An effect-level data frame. Include source_id or map the source column in qtp_prepare first.}
\item{relation,year,effect,source}{Column names. qtp accepts bare or quoted names; qtp_prepare takes strings.}
\item{se}{Sampling standard error in scoring functions and simulations, or the SE column name in data preparation and fitting.}
\item{founder}{Earliest eligible observed estimate per relation, or supplied delta and optional delta_se, anchor_id, and anchor_year columns.}
\item{exclude_founders}{Exclude all rows sharing an anchor source and rows of unknown anchor identity. This source filter alone allows different sources in the same year. For external commitments give the external anchor a distinct ID.}
\item{framework}{Evidence series included in summaries and trajectories. The fit retains underlying scores for auditing.}
\item{alpha,beta,thresholds}{Wald error parameters. Sensitivity includes the fitted pair plus the specified symmetric alternatives.}
\item{estimate,delta,delta_se}{Observed effect, commitment, and prior standard deviation on one common scale.}
\item{fit,object,x}{A qtp fit.}
\item{by}{Grouping level for available-case totals and mean absolute error.}
\item{score}{Raw or variance-scaled signed HQ or log Bayes factor, as allowed by the fitted framework.}
\item{years,drift}{Increasing observation years and additive change in true effect per calendar year.}
\item{y,...}{Additional method arguments. Arguments to sensitivity are forwarded to qtp_sensitivity.}
\item{type}{Annual contributions or observed versus predicted effects.}
}
\details{Earliest-year ties are unresolved. Provide an explicit anchor to resolve them. Provided anchors may vary by row. Optional metric and se_metric columns enable scale checks. original_metric flags d/g conversions for review. Optional primary_studies contains semicolon-separated canonical IDs. Overlap is assessed within relation across distinct source IDs. Missing memberships yield unknown overlap unless sharing can already be demonstrated. Absence of IDs limits the checks. Repeated rows from one source are flagged separately. Temporal holdouts use strict publication years. Trajectories report an included-row count for each year. Years containing only verified excluded founders have missing totals and do not interrupt subsequent cumulative scores. A period with no usable score and unresolved identity or eligible missing data interrupts the cumulative series. Totals are descriptive when observations are dependent.}
\value{qtp returns a qtp_fit with all rows, scoring columns, inclusion indicators and settings. The HQ functions return numeric vectors; calibration, summaries, trajectories, diagnostics and sensitivity return data frames. Plot methods return ggplot objects. Simulations draw independent normal observations about a known linear trajectory using the current R random-number state.}
\examples{
set.seed(18)
d <- qtp_simulate()
f <- qtp(d, founder = "provided")
summary(f)
diagnostics(f)
sensitivity(f)
}
