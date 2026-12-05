# as.data.frame(), summary() and print() work

    Code
      print(chk)
    Output
      Assumption checks for a qtp_fit: 341 scored rows (339 with skill) from 51
        sources in 35 relations
      tau = 'relation' (DL); auxiliary tau for checks: PM; resampling: none (B = 0)
      45 checks: 2 serious, 19 warning, 17 note, 6 ok, 1 skipped (75 findings in
        x$flags)
      
      1. Data integrity
        [serious] McEachan2011: 20 (estimate, SE) pairs repeat across relations:
                  Att_to_Beh = SN_to_Int (6 of 6 rows), Att_to_Int = PBC_to_Beh (6 of
                  6 rows), Int_to_Beh = PB_to_Beh (4 of 4 rows), PBC_to_Int =
                  SN_to_Beh (4 of 6 rows). Chance cannot produce this; check the
                  source for a transcription shift.
        [warning] 5 row(s) have the opposite sign to the rest of their relation and
                  |rstudent| > 3: TopaMoriano2010 Att_to_PBC (-0.34), Li2019
                  Int_to_Beh (-0.29), Li2019 PBC_to_Beh (-0.23), TopaMoriano2010
                  PBC_to_Beh (-0.20), TopaMoriano2010 PBC_to_Int (-0.24). Check for
                  reverse-coded scales.
        [warning] Implied N from (1 - r^2)/SE: median 667, 95th percentile 22592. 1
                  row(s) imply fewer than 10 participants: Trafimow2002 Att_to_Int.
        [note]    6 other relation pair(s) share 1-2 values within a source
                  (McEachan2011, Albarracin2001, Manning2009, Rivis2003 and 2 more);
                  plausible at 2-decimal rounding.
        [note]    9 estimates lie more than 3 SD from the rest of their relation (0.9
                  expected).
        [note]    60.5% of SEs look back-computed from 2-decimal CIs (SE x 3.92 is a
                  multiple of .01); 32 of them (25 scored) could be off by 25% or
                  more. They hold 6.6% of unscaled HQ.
        [ok]      within_relation_duplicates
        [skipped] No CI columns: estimates were not checked against their intervals.
      
      2. Heterogeneity (tau)
        [warning] DL tau lies outside its Q-profile 95% CI in 6 relations: Att_to_Beh
                  (tau_DL 0.38), Att_to_PBC (tau_DL 0.41), Int_to_Beh (tau_DL 0.08),
                  PBC_to_Beh (tau_DL 0.25), PBC_to_Int (tau_DL 0.25), SN_to_Int
                  (tau_DL 0.10).
        [warning] one estimate moves DL tau by more than a factor of 1.50 in 6
                  relations: Att_to_Beh (loo_ratio 0.29), Att_to_Int (loo_ratio
                  0.49), Att_to_PBC (loo_ratio 0.31), PBC_to_Beh (loo_ratio 0.42),
                  PBC_to_Int (loo_ratio 0.27), PB_to_Int (loo_ratio 0.30).
        [warning] With Paule-Mandel tau: 95% coverage 0.812 (fit 0.903), mean z^2
                  1.93 (1.25), skill_crps -0.0592 (-0.0513), skill_log -0.707
                  (-0.423).
        [warning] With leave-one-out tau (each scored row left out of its own tau; 17
                  row(s) without two other estimates use the median tau): 95%
                  coverage 0.894 (fit 0.903), mean z^2 1.64 (1.25), skill_crps
                  -0.0513 (-0.0513), skill_log -0.366 (-0.423).
        [note]    17 relation(s) (17 scored rows) have only two estimates; when the
                  commitment is one of them, |z| <= 1 and coverage is 100% by
                  construction.
        [note]    6 relation(s) (12 scored rows) estimate tau from 3-4 estimates;
                  their Q-profile upper limits reach 1.787.
        [ok]      tau_estimator_ratio, tau_fallback
      
      3. Independence and dependence
        [warning] Rows from one source are correlated: relation-adjusted ICC of z =
                  0.33, design effect 5.54, so the 341 scored rows carry the
                  information of about 62 independent rows. Mean z, coverage and the
                  PIT tests on all rows treat them as independent; see the
                  one-row-per-source results below.
        [note]    Skill differences are less clustered (ICC 0.044 for skill_crps,
                  0.090 for skill_log; design effects 1.61, 2.25); summary() already
                  clusters their SEs by source.
        [note]    51 sources, but the largest holds 50 of 339 skill rows: they act
                  like 22.7 equal sources. CR2 SE of skill_log 0.0468 (CR1 0.0469)
                  with Satterthwaite df 21.9; use t(22) rather than the normal
                  distribution for intervals.
        [note]    24 of 34 relations with skill rows have fewer than 10 sources (18
                  have fewer than 2), so their own skill SEs are unreliable or
                  undefined.
        [note]    Primary-study overlap between sources is unknown (no
                  primary_studies column). Unknown is not the same as absent:
                  overlapping meta-analyses are pooled by the reference and tau as if
                  disjoint.
      
      4. Normality, calibration and scale
        [warning] Commitments: 8.5% of rows below the 2.5% predictive quantile and
                  1.2% above the 97.5% quantile (2.5% each expected); 3 rows with |z|
                  > 3 (0.9 expected).
        [warning] Att_to_Beh: commitment intervals too narrow (n 26; 50% coverage
                  0.19, 95% coverage 1.00).
        [warning] Att_to_Int: commitment intervals too narrow (n 48; 50% coverage
                  0.00, 95% coverage 0.48).
        [warning] Commitment intervals too wide in 4 relations: Att_to_PBC (cov50
                  0.83), PBC_to_Beh (cov50 0.82), PBC_to_Int (cov50 0.98), SN_to_Int
                  (cov50 0.83).
        [warning] Int_to_Beh: reference intervals too narrow (n 45; 50% coverage
                  0.42, 95% coverage 0.84).
        [warning] Reference intervals too wide (model check) in 5 relations:
                  Att_to_Beh (cov50 0.96), Att_to_Int (cov50 0.66), Att_to_PBC (cov50
                  0.83), PBC_to_Beh (cov50 0.74), PBC_to_Int (cov50 0.93).
        [warning] Treated as correlations because every estimate and commitment lies
                  in (-1, 1): in 168 of 341 scored rows (49%) the commitment's normal
                  predictive puts more than 5% of its mass outside [-1, 1] (maximum
                  35%, Att_to_Beh); 73 rows have |r| > .5. Consider refitting on the
                  Fisher z scale (qtp_fisher_z()); skill_log changes with the scale.
        [note]    Commitments' PIT: Anderson-Darling A^2 = 20.81 (p < 1e-6) and KS p
                  < 1e-6 on all 341 rows (no one-row-per-source draws: B = 0). Mean z
                  -0.38, SD 1.05; deciles 59 40 40 38 37 40 29 25 19 14.
        [note]    Reference forecaster's (model check) PIT: Anderson-Darling A^2 =
                  4.82 (p 0.003) and KS p 0.040 on all 339 rows (no
                  one-row-per-source draws: B = 0). Mean z -0.01, SD 0.95; deciles 21
                  27 31 36 46 51 44 33 33 17.
        [note]    Both fail: the shared predictive model (tau, normality, SEs,
                  dependence) is suspect, so commitment calibration cannot be
                  interpreted on its own; skill, a difference, may still be.
        [ok]      tails (reference)
      
      5. Exchangeability and comparability
        [serious] Att_to_Int: the commitment (0.870, from Kim1993b) lies 3.9
                  predictive SDs above the random-effects mean of the 48 later
                  estimates (0.509; 4.0 tau units). An empirical founder this far out
                  is not exchangeable with later estimates (different scale,
                  population or era; effect_type unknown).
        [serious] Att_to_Beh: the commitment (0.790, from Kim1993a) lies 5.1
                  predictive SDs above the random-effects mean of the 26 later
                  estimates (0.336; 5.3 tau units). An empirical founder this far out
                  is not exchangeable with later estimates (different scale,
                  population or era; effect_type unknown).
        [warning] SN_to_PBC: the commitment (0.090, from Rivis2003) lies 2.3
                  predictive SDs below the random-effects mean of the 10 later
                  estimates (0.341; -2.4 tau units). An empirical founder this far
                  out is not exchangeable with later estimates (different scale,
                  population or era; effect_type unknown).
        [warning] SN_to_PBC: estimates drift +0.174 per decade (random-effects
                  weighted, p = 0.001, k = 11); both forecasters assume a stable
                  target.
        [warning] Labels differing only in case are scored as separate relations:
                  PBC_to_Int vs PBC_to_int.
        [warning] 30 labels look like subgroup or moderator variants of another label
                  (31 rows, 1 scored), e.g. AA_to_Int_TPB (of AA_to_Int),
                  DN_to_Int_TPB (of DN_to_Int), Int_to_Beh_Adolescent (of Int_to_Beh)
                  and 27 more.
        [note]    No effect_type column: observed, corrected (disattenuated) and
                  partial correlations cannot be told apart. Large founder deviations
                  below may be scale mismatches.
        [note]    Att_to_Int: estimates drift -0.036 per decade (random-effects
                  weighted, p = 0.047, k = 49); both forecasters assume a stable
                  target.
        [note]    108 of 144 labels have a single row (0 of them scored).
        [note]    9 scored row(s) were converted from d/g/OR; their SEs must be on
                  the r scale too.
        [ok]      pet
      
      6. Influence
        [warning] skill_log: dropping one row moves the mean (-0.4229, SE 0.0468) by
                  at most 1.16 SE (Li2019 Int_to_Beh (2019) #130: mean without it
                  -0.4571, SE 0.0294; range over rows -0.4571 to -0.4133).
        [warning] skill_log: dropping one source moves the mean (-0.4229, SE 0.0468)
                  by at most 1.22 SE (Li2019: mean without it -0.4591, SE 0.0297;
                  range over sources -0.4591 to -0.4131).
        [note]    skill_crps: dropping one relation moves the mean (-0.0513, SE
                  0.0028) by at most 9.57 SE (Att_to_Int: mean without it -0.0268, SE
                  0.0026; range over relations -0.0591 to -0.0268).
        [note]    skill_log: dropping one relation moves the mean (-0.4229, SE
                  0.0468) by at most 5.84 SE (Att_to_Int: mean without it -0.1657, SE
                  0.0440; range over relations -0.5297 to -0.1657).
        [note]    z: dropping one relation moves the mean (-0.3767, SE 0.0677) by at
                  most 3.58 SE (Att_to_Int: mean without it -0.1189, SE 0.0721; range
                  over relations -0.4885 to -0.1189).
        [note]    skill_log: mean -0.423, median -0.286, 10% trimmed mean -0.332. Its
                  mean is driven by tails; lead with skill_crps.
        [ok]      influence_row (skill_crps), influence_source (skill_crps),
                  influence_row (z), influence_source (z)
      
      7. Legacy HQ/TQ and Bayes factor assumptions
        [warning] HQ assumes no heterogeneity. With the fit's tau in both hypotheses,
                  166 of 341 decisions change (151 / 8 / 182 corroborate / disconfirm
                  / dead zone; with PM tau 110 change). 21 rows corroborate although
                  |z| > 1.96.
        [note]    The 5 largest rows hold 5.7% of variance-scaled signed TQ (20.11)
                  and 39.2% of unscaled HQ.
        [note]    13 Bayes factors favour delta although the estimate is closer to
                  zero; with tau in both hypotheses, 0 do (median log BF 58.7 vs
                  2.3).
        [ok]      hq_dead_zone, hq_se_rounding
      
      Tables: x$tau, x$tau_sensitivity, x$dependence, x$calibration, x$coverage,
        x$scale, x$influence, x$founder, x$trend, x$labels, x$duplicates, x$sign,
        x$hq; summary(x) gives one row per check.

