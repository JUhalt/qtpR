# Roadmap

What qtpR will bring in which version, and why in this order. The work itself is in the [issues](https://github.com/JUhalt/qtpR/issues). Each version has a [milestone](https://github.com/JUhalt/qtpR/milestones) that shows what is done and what is open. A version is released when its list is done. The maintainer decides when.

## Released

**[1.0.0](https://github.com/JUhalt/qtpR/releases/tag/v1.0.0)** (December 2026). The functions, their arguments and the columns of their results stay the same for all versions 1.x.

What each version changed is in the [news](https://github.com/JUhalt/qtpR/blob/main/NEWS.md).

## 1.1.0: direct tests and complete data

*Is a stated number off? And is the example data set complete?*

- A direct test of each commitment, and of a supplied tau.
- Better tests of drift over time and of dependence between estimates.
- The completed planned-behavior data: 556 pooled correlations instead of 501.
- Guides on unique effects and on Lakatos.
- The first version for CRAN.

[What is open](https://github.com/JUhalt/qtpR/milestone/3)

## 1.2.0: Bayesian beside frequentist

*Can the data also support a number?* A *t* test can only speak against it.

- A Bayes factor beside the *t* test of each commitment, and one reading for both.
- A worked example with a theory that states its own numbers. In the present examples the numbers come from earlier studies.

[What is open](https://github.com/JUhalt/qtpR/milestone/6)

## 1.3.0: open questions of method

*What can go wrong that the package does not notice yet?* Each point needs a study of its own first, and the answer may be no.

- A check for selective publication that fits a selection model.
- An interval for the typical size of a miss.
- Forecasts from few earlier studies.

[What is open](https://github.com/JUhalt/qtpR/milestone/7)

## No version yet

Some questions about the example data wait for information that only the authors of a paper have. The rows are flagged until then. [What is open](https://github.com/JUhalt/qtpR/milestone/8)

## Rules for every version

- A new default, cut-off or check needs a source, a proof, or a simulation with rules fixed before the run.
- A check without such a basis gives a note, never a warning.
- If a result changes between versions, the news says so.

Do you miss something, or did you find an error? [Open an issue](https://github.com/JUhalt/qtpR/issues/new).
