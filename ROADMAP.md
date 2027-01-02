# Roadmap

What qtpR will bring in which version, and why in this order. The work itself is in the [issues](https://github.com/JUhalt/qtpR/issues). Each version has a [milestone](https://github.com/JUhalt/qtpR/milestones) that shows what is done and what is open. A version is released when its list is done. The maintainer decides when.

## Released

**[1.2.0](https://github.com/JUhalt/qtpR/releases/tag/v1.2.0)** (January 2027): Bayesian beside frequentist. *Can the data also support a number?* A *t* test can only speak against it.

- A Bayes factor beside the *t* test of each commitment, and one reading for both.
- A worked example with two theories that state their own numbers.

**[1.1.0](https://github.com/JUhalt/qtpR/releases/tag/v1.1.0)** (January 2027): direct tests and complete data. *Is a stated number off? And is the example data set complete?*

- A direct test of each commitment, and of a supplied tau.
- Better tests of drift over time and of dependence between estimates.
- The completed planned-behavior data: 556 pooled correlations instead of 501.
- Guides on unique effects and on Lakatos.

**[1.0.0](https://github.com/JUhalt/qtpR/releases/tag/v1.0.0)** (December 2026). In all versions 1.x, the functions, their arguments and the columns of `fit$rows` that `?qtp` names keep their names and their meaning.

What each version changed is in the [news](https://github.com/JUhalt/qtpR/blob/main/NEWS.md).

## 1.3.0: open questions of method, and the first version for CRAN

*What can go wrong that the package does not notice yet?* Each point needs a study of its own first, and the answer may be no.

- A check for selective publication: proposed as `significance_line` in `qtp_check()`, a note at most ([study](https://github.com/JUhalt/qtpR/blob/main/studies/sim27-converted-results/report/RECORD.md)).
- The first version for CRAN. Versions before it are on GitHub and R-universe. One submission for three versions saves the reviewers and the users two rounds.

Three other questions are answered, all with no. The package gets no interval for the typical size of a miss ([study](https://github.com/JUhalt/qtpR/blob/main/studies/size-of-a-miss/README.md)). Forecasts from few earlier studies keep the normal distribution ([study](https://github.com/JUhalt/qtpR/blob/main/studies/few-earlier-studies/README.md)). The running average gets no robust form, which single odd studies would move less ([study](https://github.com/JUhalt/qtpR/blob/main/studies/robust-reference/README.md)). Leaving the odd study out shows more.

[What is open](https://github.com/JUhalt/qtpR/milestone/7)

## No version yet

Some questions about the example data wait for information that only the authors of a paper have. The rows are flagged until then. [What is open](https://github.com/JUhalt/qtpR/milestone/8)

## Rules for every version

- A new default, cut-off or check needs a source, a proof, or a simulation with rules fixed before the run.
- A check without such a basis gives a note, never a warning.
- If a result changes between versions, the news says so.

Do you miss something, or did you find an error? [Open an issue](https://github.com/JUhalt/qtpR/issues/new).
