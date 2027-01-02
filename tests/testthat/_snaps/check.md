# as.data.frame(), summary() and print() work

    Code
      print(chk)
    Output
      Assumption checks for a qtp_fit: 341 scored rows (339 with skill) from 51
        sources in 35 relations
      tau = 'relation' (DL); auxiliary tau for checks: PM; resampling: none (B = 0)
      48 checks: 0 FAIL, 2 WARN, 37 NOTE, 5 PASS, 4 N/A (75 findings in x$flags)
      
        NOTE  1. Data integrity (7 checks)
              note past an untested cut-off: duplicate_values, sign_suspect,
                se_rounding, implied_n; note: outliers
        NOTE  2. Heterogeneity (tau) (8 checks)
              note past an untested cut-off: tau_dl_outside_ci, tau_influential_row;
                note: tau_k_small, tau_sensitivity, tau_hindsight
        NOTE  3. Independence and dependence (5 checks)
              note past an untested cut-off: icc_z; note: icc_skill, cluster_df,
                few_clusters_relation, overlap
        WARN  4. Normality, calibration and scale (9 checks)
              warn: ref_coverage_wide; note past an untested cut-off: tails,
                coverage_wide, scale_bounds; note: pit_commitment, pit_reference,
                pit_interpretation, coverage_narrow, ref_coverage_narrow
        WARN  5. Exchangeability and comparability (10 checks)
              warn: trend; note past an untested cut-off: founder_deviation,
                labels_case, labels_variants; note: effect_type, labels_single,
                converted_rows
        NOTE  6. Influence (4 checks)
              note past an untested cut-off: influence_row, influence_source; note:
                influence_relation, skill_log_tails
        NOTE  7. Legacy HQ/TQ and Bayes factor assumptions (5 checks)
              note past an untested cut-off: hq_tau_decisions, hq_se_rounding; note:
                hq_concentration, hq_bf_tau
      
      FAIL = assumption likely violated; WARN = possible problem; NOTE = worth
        reading (descriptive, a known limitation, or a finding too weak for a
        warning); PASS = no problem found; N/A = could not be tested.
      Past an untested cut-off: chance alone may do this often, so it is not a
        verdict. It may still be a real problem: read these notes first.
      print(x, detail = TRUE) shows each test's result and what to try next;
        summary(x) gives one row per check with its verdict and advice.

---

    Code
      print(chk, detail = TRUE)
    Output
      Assumption checks for a qtp_fit: 341 scored rows (339 with skill) from 51
        sources in 35 relations
      tau = 'relation' (DL); auxiliary tau for checks: PM; resampling: none (B = 0)
      48 checks: 0 FAIL, 2 WARN, 37 NOTE, 5 PASS, 4 N/A (75 findings in x$flags)
      
      1. Data integrity: NOTE
        [NOTE] McEachan2011: 20 (estimate, SE) pairs repeat across relations:
               Att_to_Beh = SN_to_Int (6 of 6 rows), Att_to_Int = PBC_to_Beh (6 of 6
               rows), Int_to_Beh = PB_to_Beh (4 of 4 rows), PBC_to_Int = SN_to_Beh (4
               of 6 rows). Independent studies rarely repeat like this; check the
               source for a transcription shift. [shared_pairs = 20; untested
               cut-off: >= 3, or >= 2 and >= 50% of the smaller relation]
        [NOTE] 6 other relation pair(s) share 1-2 values within a source
               (McEachan2011, Albarracin2001, Manning2009, Rivis2003 and 2 more);
               plausible at 2-decimal rounding. [isolated_links = 6; threshold: below
               the cut-off]
               Try: Re-read the source table: values repeated across relations
                    usually mean a copied or shifted block. Correct or drop the block
                    before reading any score; as.data.frame(x, what =
                    "duplicate_pairs") lists the pairs.
        [NOTE] 5 row(s) have the opposite sign to the rest of their relation and
               |rstudent| > 3: TopaMoriano2010 Att_to_PBC (-0.34), Li2019 Int_to_Beh
               (-0.29), Li2019 PBC_to_Beh (-0.23), TopaMoriano2010 PBC_to_Beh
               (-0.20), TopaMoriano2010 PBC_to_Int (-0.24). Check for reverse-coded
               scales. [rows = 5; untested cut-off: opposite sign and |rstudent| > 3]
               Try: Check the primary study for a reverse-coded scale or a lost minus
                    sign, and correct it from the source. If it is genuine, report
                    results with and without the row.
        [NOTE] 60.5% of SEs look back-computed from 2-decimal CIs (SE x 3.92 is a
               multiple of .01); 32 of them (25 scored) could be off by 25% or more.
               They hold 39.7% of unscaled HQ (absolute values). [share_rounded =
               0.605; untested cut-off: >= 20% with errors >= 25%]
               Try: Where the source gives N, recompute the SE of r as (1 -
                    r^2)/sqrt(N - 1) instead of from a rounded interval, or move the
                    whole analysis to Fisher z (qtp_fisher_z(r, n) converts estimates
                    and SEs; convert the commitments too); treat log scores and HQ of
                    these rows with caution.
        [NOTE] Implied N from ((1 - r^2)/SE)^2 + 1: median 667, 95th percentile
               22592. 1 row(s) imply fewer than 10 participants: Trafimow2002
               Att_to_Int. [rows_N_lt_min = 1; untested cut-off: implied N >= 10]
               Try: An SE implying implausibly few participants (or far more than
                    reported) is usually an extraction error or a different metric:
                    check the source and recompute the SE.
        [NOTE] 9 estimates lie more than 3 SD from the rest of their relation (0.9
               expected): Kim1993a Att_to_Beh (0.79), Kim1993b Att_to_Int (0.87),
               TopaMoriano2010 Att_to_Int (0.16), TopaMoriano2010 Att_to_PBC (-0.34),
               Li2019 Int_to_Beh (-0.29) and 4 more. [rstudent_gt_cut = 9; threshold:
               Poisson p >= 0.01]
               Try: Inspect the listed rows in the source and repair errors. If a row
                    is genuine, keep it in the main result. Then leave it out of the
                    data, run qtp() again, and report both results. Say how you chose
                    the row: one far row is often there by chance. The influence
                    checks do not replace this. They leave out only its scores and
                    keep it in the running average.
        [PASS] within_relation_duplicates
        [N/A]  No CI columns: estimates were not checked against their intervals.
      
      2. Heterogeneity (tau): NOTE
        [NOTE] DL tau lies outside its Q-profile 95% CI in 6 relations (untested
               cut-off): Att_to_Beh (tau_DL 0.38), Att_to_PBC (tau_DL 0.41),
               Int_to_Beh (tau_DL 0.08), PBC_to_Beh (tau_DL 0.25), PBC_to_Int (tau_DL
               0.25), SN_to_Int (tau_DL 0.10).
               Try: DL tau is unreliable in these relations (often one row with a
                    tiny SE dominates). Compare it with PM and REML tau in x$tau and
                    with the scores under them in x$tau_sensitivity, and check the
                    most influential row.
        [NOTE] one estimate moves DL tau by more than a factor of 1.50 in 6 relations
               (untested cut-off): Att_to_Beh (loo_ratio 0.29), Att_to_Int (loo_ratio
               0.49), Att_to_PBC (loo_ratio 0.31), PBC_to_Beh (loo_ratio 0.42),
               PBC_to_Int (loo_ratio 0.27), PB_to_Int (loo_ratio 0.30).
               Try: One estimate drives tau: check that row (data integrity), and
                    report results with it removed.
        [NOTE] 17 relation(s) (17 scored rows) have only two estimates; when the
               commitment is one of them, |z| <= 1 and coverage is 100% by
               construction. [relations_k2 = 17; threshold: k >= 3]
        [NOTE] 8 relation(s) (20 scored rows) estimate tau from 3-9 estimates; their
               Q-profile upper limits reach 1.787. Coverage says little in relations
               this small (see "Relations with few rows" in ?qtp). [relations_k3 = 8;
               threshold: k >= 10]
               Try: With few estimates tau is barely identified, and when a relation
                    has only two and the commitment is one of them, its coverage is
                    100% by construction. Report these relations as descriptive, or
                    supply tau (tau = a number, or a named vector with one value per
                    relation).
        [NOTE] With Paule-Mandel tau: 95% coverage 0.812 (fit 0.903), mean z^2 1.93
               (1.25), skill_crps -0.0592 (-0.0513), skill_log -0.707 (-0.423).
               Descriptive: no threshold for a change is warranted (see ?qtp_check).
               [coverage_95 = 0.812; threshold: descriptive: no threshold is
               warranted]
               Try: Descriptive: compare the scores under the fit's tau and under
                    Paule-Mandel tau (x$tau_sensitivity). No threshold for a large
                    change is warranted, so judge whether a conclusion depends on the
                    choice; if it does, report both sets of results.
        [NOTE] With leave-one-out tau (each scored row left out of its own tau; 17
               row(s) without two other estimates use the median tau): 95% coverage
               0.894 (fit 0.903), mean z^2 1.64 (1.25), skill_crps -0.0513 (-0.0513),
               skill_log -0.366 (-0.423). Descriptive: no threshold for a change is
               warranted (see ?qtp_check). [coverage_95 = 0.894; threshold:
               descriptive: no threshold is warranted]
               Try: Descriptive: the leave-one-out row shows how much each scored row
                    informs its own tau (x$tau_sensitivity). No threshold for a large
                    change is warranted; if a conclusion depends on it, report the
                    leave-one-out results. A refit with tau = "prequential" uses no
                    later row, but its intervals were often too narrow in simulations
                    (see "Relations with few rows" in ?qtp).
        [PASS] tau_estimator_ratio, tau_fallback
        [N/A]  The fit estimated tau from the data, so there is no supplied tau to
               test.
      
      3. Independence and dependence: NOTE
        [NOTE] Sign-flip test of whether estimates of one source are alike in
               different relations: p 0.002 (16 relations with rows of several
               sources). It is not reliable when small studies give larger estimates.
               Relation-adjusted ICC of z within one source = 0.33, design effect
               5.54: the 341 scored rows carry the information of about 62
               independent rows. Mean z, coverage and the PIT tests on all rows treat
               the rows as independent; see the one-row-per-source results below.
               [cluster_p = 0.00195; untested cut-off: p >= 0.05; design effect <=
               1.25]
               Try: Rows from the same source look correlated: read mean z, coverage
                    and the PIT tests on all rows as optimistic. Use the
                    cluster-robust (CR2) SEs and p-values for mean z and coverage in
                    x$dependence, or analyze one row per source.
        [NOTE] Clustering of the skill differences by source: ICC 0.044 for
               skill_crps, 0.090 for skill_log (design effects 1.61, 2.25); summary()
               already clusters their SEs by source. [deff_max = 2.25; threshold: <=
               2]
               Try: The skill SEs of summary(fit) are already clustered by source;
                    report the effective sample size alongside n.
        [NOTE] 51 sources, but the largest holds 50 of 339 skill rows: they act like
               22.7 equal sources. CR2 SE of skill_log 0.0468 (CR1 0.0469) with
               Satterthwaite df 21.9; use t(22) rather than the normal distribution
               for intervals. [df_satterthwaite = 21.9; threshold: >= 30 ok; < 4
               serious]
               Try: Too few effective clusters for reliable cluster-robust tests:
                    report skill descriptively, or add independent sources before
                    testing.
        [NOTE] 24 of 34 relations with skill rows have fewer than 10 sources (18 have
               fewer than 2), so their own skill SEs are unreliable or undefined.
               [groups_lt_min = 24; threshold: 0]
               Try: Results of single relations rest on few sources: interpret the
                    program-level aggregates (qtp_aggregate(fit, "program")) and
                    treat relation results as descriptive.
        [NOTE] Primary-study overlap between sources is unknown (no primary_studies
               column). Unknown is not the same as absent: overlapping meta-analyses
               are pooled by the reference and tau as if disjoint. [state = NA;
               threshold: known_none or declared_none]
               Try: Primary-study overlap is unknown: list each row's primary studies
                    in a primary_studies column (semicolon-separated IDs), or use the
                    study-level checkpoint mode (qtp_samples(), qtp_reviews()), which
                    counts each shared sample once.
      
      4. Normality, calibration and scale: WARN
        [WARN] Att_to_Beh: reference intervals too wide (n 26; 50% coverage 0.96, 95%
               coverage 1.00; p 4.4e-07, Holm-adjusted over 10 tested relations
               3.9e-06; tau there is flagged: DL tau lies outside its CI, one
               estimate moves tau). [cov50 = 0.962; threshold: one-sided 50%-interval
               p >= 0.025 (shared forecast error included); a warning needs 10 or
               more rows and a Holm-adjusted p < 0.025]
        [WARN] PBC_to_Int: reference intervals too wide (n 44; 50% coverage 0.93, 95%
               coverage 0.98; p 8.4e-10, Holm-adjusted over 10 tested relations
               8.4e-09; tau there is flagged: DL tau lies outside its CI, one
               estimate moves tau). [cov50 = 0.932; threshold: one-sided 50%-interval
               p >= 0.025 (shared forecast error included); a warning needs 10 or
               more rows and a Holm-adjusted p < 0.025]
        [NOTE] Att_to_Int: reference intervals too wide (n 47; 50% coverage 0.66, 95%
               coverage 0.98; p 0.020, Holm-adjusted over 10 tested relations 0.138;
               tau there is flagged: one estimate moves tau); a note, not a warning,
               because the Holm-adjusted p is not below 0.025. [cov50 = 0.66;
               threshold: one-sided 50%-interval p >= 0.025 (shared forecast error
               included); a warning needs 10 or more rows and a Holm-adjusted p <
               0.025]
        [NOTE] Att_to_PBC: reference intervals too wide (n 12; 50% coverage 0.83, 95%
               coverage 1.00; p 0.020, Holm-adjusted over 10 tested relations 0.138;
               tau there is flagged: DL tau lies outside its CI, one estimate moves
               tau); a note, not a warning, because the Holm-adjusted p is not below
               0.025. [cov50 = 0.833; threshold: one-sided 50%-interval p >= 0.025
               (shared forecast error included); a warning needs 10 or more rows and
               a Holm-adjusted p < 0.025]
        [NOTE] PBC_to_Beh: reference intervals too wide (n 34; 50% coverage 0.74, 95%
               coverage 0.97; p 0.005, Holm-adjusted over 10 tested relations 0.037;
               tau there is flagged: DL tau lies outside its CI, one estimate moves
               tau); a note, not a warning, because the Holm-adjusted p is not below
               0.025. [cov50 = 0.735; threshold: one-sided 50%-interval p >= 0.025
               (shared forecast error included); a warning needs 10 or more rows and
               a Holm-adjusted p < 0.025]
               Try: The reference forecaster is too cautious here, so tau may be
                    inflated for this relation: check the heterogeneity flags and
                    compare with PM tau. Heavy tails, skew, gross errors and SEs that
                    are too large give the same finding.
        [NOTE] Commitments: 8.5% of rows below the 2.5% predictive quantile and 1.2%
               above the 97.5% quantile (2.5% each expected); 3 rows with |z| > 3
               (0.9 expected). [tail_rate = 0.085; untested cut-off: each tail <=
               0.05, or fewer than 5 rows]
               Try: Too many estimates fall in the tails of a forecaster's predictive
                    distribution. When the commitments' misses fall in one tail, the
                    commitments are biased in that direction (see commitment_off and
                    trend); when both forecasters miss, or many rows have |z| > 3,
                    suspect the shared model (tau, SEs, normality) or outliers.
                    Skewed or heavy-tailed effects, gross errors, SEs that are too
                    small and selective publication can cause this although the
                    commitment is right.
        [NOTE] PBC_to_Int: commitment intervals too wide (n 44; 50% coverage 0.98,
               95% coverage 1.00; p 3.9e-08, Holm-adjusted over 10 tested relations
               3.9e-07); a note, not a warning, because effects that are not normal
               or SEs that are too large can cause it although the commitment is
               right. [cov50 = 0.977; untested cut-off: one-sided 50%-interval p >=
               0.025 (shared forecast error included); at most a note]
        [NOTE] SN_to_Int: commitment intervals too wide (n 47; 50% coverage 0.83, 95%
               coverage 1.00; p 8.7e-04, Holm-adjusted over 10 tested relations
               0.008); a note, not a warning, because effects that are not normal or
               SEs that are too large can cause it although the commitment is right.
               [cov50 = 0.83; untested cut-off: one-sided 50%-interval p >= 0.025
               (shared forecast error included); at most a note]
        [NOTE] PBC_to_Beh: commitment intervals too wide (n 34; 50% coverage 0.82,
               95% coverage 1.00; p 0.007, Holm-adjusted over 10 tested relations
               0.055). [cov50 = 0.824; threshold: one-sided 50%-interval p >= 0.025
               (shared forecast error included); at most a note]
               Try: Commitment intervals are too wide, so the scores are lenient: tau
                    may be inflated (see the heterogeneity checks) or the commitment
                    SD too large. Heavy tails, skew, gross errors and SEs that are
                    too large can cause this although the commitment is right.
        [NOTE] Treated as correlations because every estimate and commitment lies in
               (-1, 1): in 168 of 341 scored rows (49%) the commitment's normal
               predictive puts more than 5% of its mass outside [-1, 1] (more than 1%
               in 175 rows; maximum 35%, Att_to_Beh); 73 rows have |r| > .5. Consider
               refitting on the Fisher z scale (qtp_fisher_z()); skill_log changes
               with the scale. [share_mass_gt = 0.493; untested cut-off: < 10% of
               rows with > 5% mass outside [-1, 1]]
               Try: Predictive intervals extend past |r| = 1: analyze correlations on
                    the Fisher z scale (convert estimates and SEs with
                    qtp_fisher_z(r, n), and the commitments with atanh()); forecasts
                    on z map back inside the bounds.
        [NOTE] Commitments' PIT: Anderson-Darling A^2 = 20.81 (p < 1e-6) and KS p <
               1e-6 on all 341 rows (no one-row-per-source draws: B = 0; the
               asymptotic p treats each commitment as exact, although rows scored
               against it share its error (on average 46% of their predictive
               variance), so it rejects too often). Mean z -0.38, SD 1.05; deciles 59
               40 40 38 37 40 29 25 19 14. [ad_p = 5.21e-139; threshold: p >= 0.05]
               Try: The commitments' predictive distributions do not fit the later
                    evidence. Use the coverage, tails and founder checks to tell bias
                    (location) from overconfidence (spread). With few estimates per
                    relation, the error of an estimated tau can cause this as well.
                    So can skewed or heavy-tailed effects, wrong SEs and selective
                    publication, although the commitment is right. It is not a reason
                    to drop rows.
        [NOTE] Reference forecaster's (model check) PIT: Anderson-Darling A^2 = 4.82
               (p 0.003) and KS p 0.040 on all 339 rows (no one-row-per-source draws:
               B = 0; the asymptotic p treats each reference forecast as exact,
               although rows scored against it share its error (on average 6% of
               their predictive variance), so it rejects too often). Mean z -0.01, SD
               0.95; deciles 21 27 31 36 46 51 44 33 33 17. [ad_p = 0.0035;
               threshold: p >= 0.05]
               Try: The model shared by both forecasters (normal errors, this tau)
                    fits poorly: check outliers, tau and the SEs, and consider
                    analyzing the correlations on the Fisher z scale
                    (qtp_fisher_z()).
        [NOTE] Both fail: the shared predictive model (tau, normality, SEs,
               dependence) is suspect, so commitment calibration cannot be
               interpreted on its own; skill, a difference, may still be.
               Try: Read the commitment calibration together with the reference
                    result, as the message states. Look at the distribution of the
                    estimates as well: a wrong commitment and effects that are not
                    normal can give the same finding.
        [NOTE] Att_to_Int: commitment intervals too narrow (n 48; 50% coverage 0.00,
               95% coverage 0.48; p 0.003, Holm-adjusted over 10 tested relations
               0.027). [cov95 = 0.479; threshold: joint 50%- and 95%-interval p >=
               0.025 (shared forecast error included); at most a note, because tau
               was estimated]
               Try: Commitment intervals are too narrow: the commitment is off-center
                    or overconfident. See commitment_off; if overconfidence is the
                    issue, state a larger commitment SD. Skewed effects, wrong SEs
                    and selective publication can cause this although the commitment
                    is right.
        [NOTE] Int_to_Beh: reference intervals too narrow (n 45; 50% coverage 0.42,
               95% coverage 0.84; p 0.010, Holm-adjusted over 10 tested relations
               0.101). [cov95 = 0.844; threshold: joint 50%- and 95%-interval p >=
               0.025 (shared forecast error included); at most a note, because tau
               was estimated]
               Try: The reference forecaster is overconfident here, so tau is
                    probably too small for this relation: check the tau estimator and
                    dependence.
        [PASS] tails (reference)
      
      5. Exchangeability and comparability: WARN
        [WARN] SN_to_Int: estimates drift +0.056 per decade (19 pairs of an early and
               a late source, p = 0.004); both forecasters assume a stable target.
               [pair_trend_per_decade = 0.056; threshold: p >= 0.05 (warning below
               0.05/10)]
               Try: The estimates change over time. This does not say why: measures,
                    designs or samples may have changed too. Report the change per
                    decade and its p-value (pair_trend_per_decade and pair_trend_p in
                    x$trend). Then compare early and late studies of the same kind,
                    and look at the scores per year (qtp_aggregate(fit, "year")).
                    Meta-analyses that share primary studies can cause this finding
                    without any drift.
        [NOTE] Att_to_Int: the commitment (0.870, from Kim1993b) lies 3.9 predictive
               SDs above the random-effects mean of the 48 later estimates (0.509;
               4.0 tau units). An empirical founder this far out is not exchangeable
               with later estimates (different scale, population or era; effect_type
               unknown). [dev_z = 3.9; untested cut-off: |dev_z| <= 2]
        [NOTE] Att_to_Beh: the commitment (0.790, from Kim1993a) lies 5.1 predictive
               SDs above the random-effects mean of the 26 later estimates (0.336;
               5.3 tau units). An empirical founder this far out is not exchangeable
               with later estimates (different scale, population or era; effect_type
               unknown). [dev_z = 5.15; untested cut-off: |dev_z| <= 2]
        [NOTE] SN_to_PBC: the commitment (0.090, from Rivis2003) lies 2.3 predictive
               SDs below the random-effects mean of the 10 later estimates (0.341;
               -2.4 tau units). An empirical founder this far out is not exchangeable
               with later estimates (different scale, population or era; effect_type
               unknown). [dev_z = -2.25; untested cut-off: |dev_z| <= 2]
               Try: The commitment lies far from the later evidence. Check that it
                    uses the same effect type and metric (for example a disattenuated
                    founder); for an empirical benchmark, consider a later or
                    theory-derived starting point. Skewed effects, SEs that are too
                    large and selective publication can cause this although the
                    commitment is right.
        [NOTE] Labels differing only in case are scored as separate relations:
               PBC_to_Int vs PBC_to_int. [labels = 2; untested cut-off: 0]
               Try: Harmonize relation labels: case variants split one relation into
                    several.
        [NOTE] 30 labels look like subgroup or moderator variants of another label
               (31 rows, 1 scored), e.g. AA_to_Int_TPB (of AA_to_Int), DN_to_Int_TPB
               (of DN_to_Int), Int_to_Beh_Adolescent (of Int_to_Beh) and 27 more.
               [labels = 30; untested cut-off: 0 scored]
               Try: Labels with suffixes (for example _beta or _Z) are usually
                    different effects; recode them as separate relations or merge
                    them deliberately.
        [NOTE] No effect_type column: observed, corrected (disattenuated) and partial
               correlations cannot be told apart. Large founder deviations below may
               be scale mismatches.
               Try: Observed, corrected and partial effects are not comparable:
                    convert them to one type, or score them as separate relations.
                    Add an effect_type column if it is missing.
        [NOTE] 108 of 144 labels have a single row (0 of them scored). [labels = 108;
               threshold: descriptive]
               Try: Single-row relations get no tau of their own (they borrow it or
                    are excluded) and give no evidence about change over time; drop
                    them, merge them with their base relation if they measure the
                    same effect, or report them separately.
        [NOTE] 9 scored row(s) were converted from d/g/OR; their SEs must be on the r
               scale too. [rows = 9; threshold: 0]
               Try: Rows converted from d or odds ratios carry conversion
                    assumptions: check them, or score them separately.
        [PASS] pet
        [N/A]  No commitment could be tested against the mean of its later estimates.
               The test needs later estimates from 3 or more sources whose means
               differ, and a commitment that is not itself an estimate from the data.
               Selection near the line of significance: for single studies only. If
               every row is one study, set single_studies = TRUE in qtp_check().
      
      6. Influence: NOTE
        [NOTE] skill_log: dropping one row moves the mean (-0.4229, SE 0.0468) by at
               most 1.16 SE (Li2019 Int_to_Beh (2019) #130: mean without it -0.4571,
               SE 0.0294; range over rows -0.4571 to -0.4133). [shift_se_skill_log =
               -1.16; untested cut-off: |shift| <= 1 SE(without), no sign flip]
               Try: The result depends on one unit: check its data (see data
                    integrity). Keep it in the main result. Then leave it out of the
                    data, run qtp() again, and report both results. This check leaves
                    out only its scores and keeps it in the running average and in
                    tau, so it can miss the study that matters. Look also at the rows
                    far from the rest: subset(x$sign, outlier).
        [NOTE] skill_log: dropping one source moves the mean (-0.4229, SE 0.0468) by
               at most 1.22 SE (Li2019: mean without it -0.4591, SE 0.0297; range
               over sources -0.4591 to -0.4131). [shift_se_skill_log = -1.22;
               untested cut-off: |shift| <= 1 SE(without), no sign flip]
               Try: The result depends on one unit: check its data (see data
                    integrity). Keep it in the main result. Then leave it out of the
                    data, run qtp() again, and report both results. This check leaves
                    out only its scores and keeps it in the running average and in
                    tau, so it can miss the study that matters. Look also at the rows
                    far from the rest: subset(x$sign, outlier).
        [NOTE] skill_crps: dropping one relation moves the mean (-0.0513, SE 0.0028)
               by at most 9.57 SE (Att_to_Int: mean without it -0.0268, SE 0.0026;
               range over relations -0.0591 to -0.0268). [shift_se_skill_crps = 9.57;
               threshold: |shift| <= 1 SE(without), no sign flip]
        [NOTE] skill_log: dropping one relation moves the mean (-0.4229, SE 0.0468)
               by at most 5.84 SE (Att_to_Int: mean without it -0.1657, SE 0.0440;
               range over relations -0.5297 to -0.1657). [shift_se_skill_log = 5.84;
               threshold: |shift| <= 1 SE(without), no sign flip]
        [NOTE] z: dropping one relation moves the mean (-0.3767, SE 0.0677) by at
               most 3.58 SE (Att_to_Int: mean without it -0.1189, SE 0.0721; range
               over relations -0.4885 to -0.1189). [shift_se_z = 3.58; threshold:
               |shift| <= 1 SE(without), no sign flip]
               Try: The result depends on one unit: check its data (see data
                    integrity). Report the result with and without it. The mean
                    without it in the message is what a new run gives, too, unless
                    other relations borrow their tau.
        [NOTE] skill_log: mean -0.423, median -0.286, 10% trimmed mean -0.332. Its
               mean is driven by tails; report both, next to skill_crps.
               [mean_minus_median = -0.137; threshold: same sign and |mean - median|
               <= 1 SE]
               Try: Mean and median log skill disagree. Report both, next to the CRPS
                    skill, and see which rows cause it (influence). A few extreme
                    rows can distort the CRPS skill against the reference as well.
        [PASS] influence_row (skill_crps, z), influence_source (skill_crps, z)
      
      7. Legacy HQ/TQ and Bayes factor assumptions: NOTE
        [NOTE] HQ assumes no heterogeneity. With the fit's tau in both hypotheses,
               166 of 341 decisions change (151 / 8 / 182 corroborate / disconfirm /
               dead zone; with PM tau 110 change). 21 rows corroborate although |z| >
               1.96. [changed_share = 0.487; untested cut-off: <= 0.2]
               Try: HQ ignores heterogeneity, and many decisions change once tau is
                    included: do not base conclusions on HQ/TQ.
        [NOTE] Rows whose SE could be off by 25% or more from CI rounding hold 39.7%
               of unscaled HQ (absolute values). [hq_share = 0.397; untested cut-off:
               <= 0.25]
               Try: Rows with rounded SEs carry much of HQ: recompute their SEs from
                    N before reporting HQ.
        [NOTE] The 5 largest of the 325 rows with an HQ other than 0 hold 4.8% of
               variance-scaled TQ and 25.8% of unscaled HQ (absolute values; 5 equal
               rows would hold 1.5%). Signed TQ is 20.11. [top5_abs_share = 0.258;
               threshold: <= 0.25 ok, <= 0.5 note]
               Try: A few rows dominate TQ: report the top contributors, and lead
                    with accuracy scores.
        [NOTE] 13 Bayes factors favor delta although the estimate is closer to zero;
               with tau in both hypotheses, 0 do (median log BF 58.7 vs 2.3).
               [bf_misleading = 13; threshold: 0]
               Try: Some Bayes factors favor the commitment although it is further
                    from the estimate than zero: report the tau-aware Bayes factor
                    (given in the message; per row qtp_hq(estimate, sqrt(se^2 +
                    tau^2), delta, delta_se)$log_bf) instead.
        [PASS] hq_dead_zone
      
      Tables: x$tau, x$tau_sensitivity, x$dependence, x$calibration, x$coverage,
        x$scale, x$influence, x$founder, x$trend, x$labels, x$duplicates, x$sign,
        x$hq; summary(x) gives one row per check.

