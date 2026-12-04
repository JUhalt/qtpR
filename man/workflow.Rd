\name{qtp_read}
\alias{qtp_read}
\alias{qtp_plot}
\alias{qtp_table}
\title{Import effect estimates and present period contributions}
\usage{
qtp_read(path)
qtp_plot(periods)
qtp_table(periods, digits = 3, ...)
}
\description{Read a UTF-8 comma-separated sheet of effect estimates, or display a period summary.}
\arguments{
\item{path}{CSV file with source_id, relation, year, estimate, se, delta and delta_se. Keep extra columns for provenance.}
\item{periods}{Output from \code{qtp_periods} for a single scoring convention.}
\item{digits}{Decimal places passed to \code{knitr::kable}.}
\item{...}{Additional arguments to \code{knitr::kable}, such as format or caption.}
}
\details{One row represents one effect. Use a common metric for estimates, standard errors and predictions. Blank numeric score fields become missing. Identifiers and year are required. Store the template outside the package directory before editing. The figure marks periods with entirely missing scores at the baseline with a cross. See the README for provenance of the supplied empirical files.}
\value{A data frame retaining all CSV columns, a ggplot object, or a knitr table, respectively.}
\examples{
path <- system.file("extdata", "tpb.csv", package = "qtpR")
x <- qtp_read(path)
s <- with(x, qtp_score(estimate, se, delta, delta_se))
p <- qtp_periods(x$year, s$signed_scaled)
if (requireNamespace("ggplot2", quietly = TRUE)) qtp_plot(p)
if (requireNamespace("knitr", quietly = TRUE)) qtp_table(head(p))
}
