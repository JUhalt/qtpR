# Literature check (2026-12-11): classifying trajectories, novelty, founding estimates

A later check, on a priori precision as a rule for when a benchmark is established, is in [literature-app-2026-12-11.md](literature-app-2026-12-11.md).

Four questions came up while designing the establishment/evaluation split and the figures of trajectory types:

1. Does Trafimow's work offer a way to classify research programs?
2. Has anyone classified programs as progressive or degenerating from quantitative evidence?
3. What does the literature say about novelty, and about dating predictions?
4. Why might later evidence fall short of a founding estimate even when nothing has changed?

**Method.** One researcher searched and compiled sources. Two skeptics then checked each source independently. They confirmed the bibliographic record in Crossref, OpenAlex or PubMed, and the claimed content in the abstract or full text. The summaries below apply their corrections. 35 sources were checked; 30 were upheld as stated by both skeptics, and 5 were overstated and are corrected here. Nothing below rests on a source that failed verification. Items marked *unverified* were named by a reviewer but not checked.

## 1. Trafimow

He classifies no programs and gives no measure of appraisal over time. His work bears on the question in four ways.

- **Falsification of the TRA.** Trafimow (2009) argues that the theory of reasoned action makes risky predictions and is falsifiable under reasonable standards, that at least one of its assumptions has been falsified, and that naive falsificationism holds research back. St Quinton & Trafimow (2022) argue that failed TPB interventions often reflect weak auxiliary assumptions rather than the theory.
- **Auxiliary assumptions.** Earp & Trafimow (2015) treat theory plus auxiliaries as what a replication tests. They give a Bayesian formula for how confidence in an original finding should fall with each failed replication. This tracks belief in one finding, not the standing of a program.
- **Confirmation.** Trafimow (2017) examines two claims: that a confirmed prediction raises the theory's probability, and that it raises the probability that later predictions will succeed. Without auxiliary assumptions the first holds and the second fails. With them, the first fails and the second meets further problems. Reading a run of confirmations as progress is our extension, not his claim. Trafimow (2025) argues that Popper, Kuhn, Lakatos and Laudan all neglected the cost of ignoring refuting findings, and that it is unclear whether their lessons carry over to psychology.
- **Precision before data (the a priori procedure).** Trafimow & MacDonald (2017) fix in advance how close sample means must be to population means, and with what probability, and derive the sample size for k groups. For one mean this gives n = (z/f)²; for f = .10 and c = .95 that is 385. The single-mean equation may first appear in an earlier Trafimow paper (*unverified*). Trafimow (2018) defines replication by both samples' closeness to their population means. Trafimow & Myüz (2019) found that no area of psychology had strong precision. Trafimow & Uhalt (2020) found that sample-based confidence intervals estimate the a priori intervals poorly.

**Use for qtpR.** The a priori procedure gives a defensible way to judge whether a founding estimate is precise enough to serve as a benchmark. Trafimow does not apply it to trajectories. Using it here would be a new rule, so it needs a test first (see the decision register).

## 2. Quantitative appraisal of programs

No published method was found that sorts programs into progressive or degenerating from dated quantitative evidence with validated thresholds. This rests on searches, not a systematic review.

- **Meehl (1990)** justifies defending a theory only by a track record of risky predictions that came true or nearly so. He proposes a corroboration index Ci: closeness of the observed to the predicted value times the intolerance (narrowness) of the prediction, both relative to the Spielraum, averaged over experiments into a cumulative index. A second index covers predictions of function form. He notes that Ci is not intrinsically diachronic but could be plotted over time. This is the closest precedent for qtpR's accuracy scores.
- **Formal follow-up.** Hogarty (2003, dissertation) studies a multivariate extension of Ci for path models by Monte Carlo. Hogarty (2000) and Waller & Meehl (2002) treat the index directly (*unverified*).
- **Cliometrics.** Meehl (1992) and Faust & Meehl (1992, 2002) propose studying the history of science actuarially: sample episodes and analyze them psychometrically to test which appraisal methods work. Meehl continued this in Cliometric Metatheory II (2002). It remained a program of proposals, not a classifier.
- **The 1980s debate.** Serlin & Lapsley (1985) use Lakatos to propose a "good-enough" principle: test a prediction against a stated range around the predicted value, not against zero. Gholson & Barker (1985) apply Lakatos and Laudan to episodes in physics and psychology. Dar (1987) belongs to the same debate; its argument was not checked.
- **Qualitative verdicts.** Ketelaar & Ellis (2000) judge evolutionary psychology progressive; Egeland (2022) judges theories of independent intelligences degenerating; Urbach (1974) appraises the IQ debate. Elman & Elman (2003) appraise international-relations programs, find strengths and limits in Lakatos's criteria, and conclude that metrics of progress are needed. All reach their verdicts by argument, not by a computed score.
- **Witte and colleagues.** Witte & Zenker (2017) lay the groundwork: the "induction quality" of data and the "corroboration quality" of hypotheses, a likelihood ratio between point hypotheses, often against zero. The named HQ and TQ indices come from later work. The content of Witte (2025) was checked for metadata only.

**Use for qtpR.** The README's history section now cites Meehl's index and the 2017 paper's own terms. The accuracy-core classification rule has no precedent in this literature; its only support so far is the validation simulation (Study 2), which cannot establish validity for real programs.

## 3. Novelty and dating predictions

- **Lakatos (1970).** A program is theoretically progressive when each new version predicts novel facts, empirically progressive when some are confirmed, and degenerating otherwise. Novelty is comparative, and a degenerating verdict is never final.
- **Kinds of novelty** (Barnes, SEP 2022): temporal novelty (the fact was unknown when the theory was built); problem or heuristic novelty (Zahar 1973: the theory was not designed to explain it); use-novelty (Gardner 1982 named it and set it against problem-novelty; Worrall developed it: the theory could have been built without the datum); comparative novelty (Musgrave 1974: the best rival does not yield the fact). Worrall (2014) holds that time order does not matter in itself; use in construction does.
- **Prediction versus accommodation.** Hitchcock & Sober (2004) hold that accommodation is defective only when the fitting method fails to guard against overfitting. A good fit to data used in construction is therefore weak evidence only when that risk is not controlled.
- **Dating.** Preregistration separates prediction from postdiction by fixing hypotheses and analyses before outcomes are seen (Nosek et al. 2018). Lakens (2019) locates its value in letting others judge how severely a hypothesis was tested.

**Use for qtpR.** The default `holdout = "source"` scores a commitment only against evidence it could not have used. That makes a date, or the source's identity, a checkable stand-in for use-novelty. A founding estimate scored against itself would count accommodation as prediction. This is the warrant for the establishment/evaluation split. It is a design choice consistent with out-of-sample forecast evaluation, not something the philosophy literature settles.

## 4. Why later estimates fall short of founding ones

The direction is consistent across fields; the size varies by field and is sometimes small (Fanelli et al. 2017).

- **Significance filter.** True effects discovered in underpowered studies are expected to be inflated; Ioannidis (2008) recommends adjusting them down. Gelman & Carlin (2014) give a design calculation for the exaggeration ratio (Type M error).
- **Early extremes.** Ioannidis & Trikalinos (2005) found early extreme and opposing estimates in genetic-association meta-analyses, but not in randomized trials.
- **Declines.** Jennions & Møller (2002) found effect sizes falling with publication year across 44 ecological meta-analyses. Pietschnig et al. (2019) found declines about twice as often as increases in intelligence research, larger when the first study was small. Schooler (2011) discusses the decline effect and calls for unpublished results to be made available.
- **Time-lag bias.** In Ioannidis (1998), the median time from start of enrollment to publication was 6.5 years for negative trials against 4.3 for positive ones; most of the gap arose after completion (3.0 against 1.7 years).
- **Replications.** Kvarven et al. (2020) found meta-analytic effects almost three times those of preregistered multi-lab replications in 15 topics, and bias corrections did not close the gap.

**Use for qtpR.** A falling HQ against a founding δ is expected even when the true effect is constant. In Study 2a, with the true effect held constant, per-test HQ fell in 84–89% of simulated programs under the `source` and `later` holdouts, against about half (.51) in cells without artifacts. So a decline is not by itself evidence of degeneration. Comparing commitments with a reference forecaster that uses only the evidence available at the time (qtpR's skill scores) separates this regression from a failing theory.

## References

- Barnes, E. C. (2022). Prediction versus accommodation. *Stanford Encyclopedia of Philosophy* (first published 2018). https://plato.stanford.edu/entries/prediction-accommodation/
- Dar, R. (1987). Another look at Meehl, Lakatos, and the scientific practices of psychologists. *American Psychologist, 42*(2), 145–151. https://doi.org/10.1037/0003-066X.42.2.145
- Earp, B. D., & Trafimow, D. (2015). Replication, falsification, and the crisis of confidence in social psychology. *Frontiers in Psychology, 6*, 621. https://doi.org/10.3389/fpsyg.2015.00621
- Egeland, J. (2022). Theories of independent intelligences as a Lakatosian research program. *Philosophia, 50*(5), 2441–2456. https://doi.org/10.1007/s11406-022-00565-1
- Elman, C., & Elman, M. F. (Eds.). (2003). *Progress in international relations theory*. MIT Press. https://doi.org/10.7551/mitpress/5627.001.0001
- Fanelli, D., Costas, R., & Ioannidis, J. P. A. (2017). Meta-assessment of bias in science. *PNAS, 114*(14), 3714–3719. https://doi.org/10.1073/pnas.1618569114
- Faust, D., & Meehl, P. E. (1992). Using scientific methods to resolve questions in the history and philosophy of science: Some illustrations. *Behavior Therapy, 23*(2), 195–211. https://doi.org/10.1016/S0005-7894(05)80381-8
- Faust, D., & Meehl, P. E. (2002). Using meta-scientific studies to clarify or resolve questions in the philosophy and history of science. *Philosophy of Science, 69*(S3), S185–S196. https://doi.org/10.1086/341845
- Gelman, A., & Carlin, J. (2014). Beyond power calculations. *Perspectives on Psychological Science, 9*(6), 641–651. https://doi.org/10.1177/1745691614551642
- Gholson, B., & Barker, P. (1985). Kuhn, Lakatos, and Laudan. *American Psychologist, 40*(7), 755–769. https://doi.org/10.1037/0003-066X.40.7.755
- Hitchcock, C., & Sober, E. (2004). Prediction versus accommodation and the risk of overfitting. *BJPS, 55*(1), 1–34. https://doi.org/10.1093/bjps/55.1.1
- Ioannidis, J. P. A. (1998). Effect of the statistical significance of results on the time to completion and publication of randomized efficacy trials. *JAMA, 279*(4), 281–286. https://doi.org/10.1001/jama.279.4.281
- Ioannidis, J. P. A. (2008). Why most discovered true associations are inflated. *Epidemiology, 19*(5), 640–648. https://doi.org/10.1097/EDE.0b013e31818131e7
- Ioannidis, J. P. A., & Trikalinos, T. A. (2005). Early extreme contradictory estimates may appear in published research. *Journal of Clinical Epidemiology, 58*(6), 543–549. https://doi.org/10.1016/j.jclinepi.2004.10.019
- Jennions, M. D., & Møller, A. P. (2002). Relationships fade with time. *Proceedings of the Royal Society of London B, 269*(1486), 43–48. https://doi.org/10.1098/rspb.2001.1832
- Ketelaar, T., & Ellis, B. J. (2000). Are evolutionary explanations unfalsifiable? *Psychological Inquiry, 11*(1), 1–21. https://doi.org/10.1207/S15327965PLI1101_01
- Kvarven, A., Strømland, E., & Johannesson, M. (2020). Comparing meta-analyses and preregistered multiple-laboratory replication projects. *Nature Human Behaviour, 4*(4), 423–434. https://doi.org/10.1038/s41562-019-0787-z
- Lakatos, I. (1970). Falsification and the methodology of scientific research programmes. In I. Lakatos & A. Musgrave (Eds.), *Criticism and the growth of knowledge* (pp. 91–196). Cambridge University Press. https://doi.org/10.1017/CBO9781139171434.009
- Lakens, D. (2019). The value of preregistration for psychological science: A conceptual analysis. *Japanese Psychological Review, 62*(3), 221–230. https://doi.org/10.24602/sjpr.62.3_221
- Meehl, P. E. (1990). Appraising and amending theories. *Psychological Inquiry, 1*(2), 108–141. https://doi.org/10.1207/s15327965pli0102_1
- Meehl, P. E. (1992). Cliometric metatheory: The actuarial approach to empirical, history-based philosophy of science. *Psychological Reports, 71*, 339–467.
- Meehl, P. E. (2002). Cliometric metatheory: II. Criteria scientists use in theory appraisal and why it is rational to do so. *Psychological Reports, 91*(2), 339–404. https://doi.org/10.2466/pr0.2002.91.2.339
- Musgrave, A. (1974). Logical versus historical theories of confirmation. *BJPS, 25*(1), 1–23. https://doi.org/10.1093/bjps/25.1.1
- Nosek, B. A., Ebersole, C. R., DeHaven, A. C., & Mellor, D. T. (2018). The preregistration revolution. *PNAS, 115*(11), 2600–2606. https://doi.org/10.1073/pnas.1708274114
- Pietschnig, J., Siegel, M., Eder, J. S. N., & Gittler, G. (2019). Effect declines are systematic, strong, and ubiquitous. *Frontiers in Psychology, 10*, 2874. https://doi.org/10.3389/fpsyg.2019.02874
- Schooler, J. (2011). Unpublished results hide the decline effect. *Nature, 470*(7335), 437. https://doi.org/10.1038/470437a
- Serlin, R. C., & Lapsley, D. K. (1985). Rationality in psychological research: The good-enough principle. *American Psychologist, 40*(1), 73–83. https://doi.org/10.1037/0003-066X.40.1.73
- St Quinton, T., & Trafimow, D. (2022). The unappreciated relevance of auxiliary assumptions for evaluating theory-based interventions in health psychology. *Theory & Psychology, 32*(6), 915–930. https://doi.org/10.1177/09593543221113263
- Trafimow, D. (2009). The theory of reasoned action: A case study of falsification in psychology. *Theory & Psychology, 19*(4), 501–518. https://doi.org/10.1177/0959354309336319
- Trafimow, D. (2017). Implications of an initial empirical victory for the truth of the theory and additional empirical victories. *Philosophical Psychology, 30*(4), 415–437. https://doi.org/10.1080/09515089.2016.1274023
- Trafimow, D. (2018). An a priori solution to the replication crisis. *Philosophical Psychology, 31*(8), 1188–1214. https://doi.org/10.1080/09515089.2018.1490707
- Trafimow, D. (2025). Theory-refuting findings in psychology: How much should they matter? *Journal for the Theory of Social Behaviour, 55*(1), e70000. https://doi.org/10.1111/jtsb.70000
- Trafimow, D., & MacDonald, J. A. (2017). Performing inferential statistics prior to data collection. *Educational and Psychological Measurement, 77*(2), 204–219. https://doi.org/10.1177/0013164416659745
- Trafimow, D., & Myüz, H. A. (2019). The sampling precision of research in five major areas of psychology. *Behavior Research Methods, 51*(5), 2039–2058. https://doi.org/10.3758/s13428-018-1173-x
- Trafimow, D., & Uhalt, J. (2020). The inaccuracy of sample-based confidence intervals to estimate a priori ones. *Methodology, 16*(2), 112–126. https://doi.org/10.5964/meth.2807
- Witte, E. H., & Zenker, F. (2017). From discovery to justification: Outline of an ideal research program in empirical psychology. *Frontiers in Psychology, 8*, 1847. https://doi.org/10.3389/fpsyg.2017.01847
- Worrall, J. (2014). Prediction and accommodation revisited. *Studies in History and Philosophy of Science A, 45*, 54–61. https://doi.org/10.1016/j.shpsa.2013.10.001
- Zahar, E. (1973). Why did Einstein's programme supersede Lorentz's? (I). *BJPS, 24*(2), 95–123. https://doi.org/10.1093/bjps/24.2.95
