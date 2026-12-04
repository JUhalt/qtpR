\name{qtp_checkpoint}
\alias{qtp_checkpoint}
\alias{qtp_compare}
\title{Compare evidence memberships or predictions at dated checkpoints}
\description{Identify reused primary samples, compute sampling covariance for fixed-weight checkpoints, or compare two predictions on held-out observations.}
\usage{
qtp_checkpoint(previous, current, history = previous, effects = NULL,
               variances = NULL, previous_weights = NULL, current_weights = NULL)
qtp_compare(estimate, se, predecessor, revised)
}
\arguments{
\item{previous,current}{Complete character vectors of distinct contributing sample IDs for the same relation, endpoint and effect metric.}
\item{history}{Union of all samples used through the previous checkpoint.}
\item{effects,variances}{Optional named primary estimates and their sampling variances on a common scale. Each shared ID must denote the same estimate.}
\item{previous_weights,current_weights}{Optional positive fixed weights named by sample. Defaults to inverse sampling variance. Weights are normalized separately within checkpoints.}
\item{estimate,se}{Held-out observations and their positive sampling standard errors.}
\item{predecessor,revised}{Fixed quantitative predictions for the same observations on the same scale. Scalars or aligned vectors.}
}
\details{Supply included samples, excluding papers cited as background. Missing membership lists cannot identify overlap. The weighted calculation assumes independent primary estimates, identical data for shared IDs, and weights treated as fixed. It describes the sampling component for linear weighted means. Random effects, estimated weights, dependent outcomes and partially shared participants require additional covariance information. First-seen refers to first inclusion in the supplied history, irrespective of publication date. The fresh-only mean renormalizes current weights. Its SE conditions on those weights.}
\value{The checkpoint list identifies shared, added, dropped and first-seen IDs, Jaccard overlap and the fraction of the current membership also present in the previous checkpoint. With variances it adds the covariance, correlation and SE of change. With effects it also gives pooled means and a fresh-only estimate and SE. qtp_compare returns paired absolute-error and squared-error gains and row-level normal log likelihood ratios. Positive values favor the revision. Multiple rows may share samples; no joint evidence calculation is assumed.}
\examples{
a <- paste0("s", 1:6)
b <- paste0("s", c(1,3,4,5,7:10))
qtp_checkpoint(a,b)
qtp_compare(.4,.1,predecessor=.1,revised=.4)
}
