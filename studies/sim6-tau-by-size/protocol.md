# sim6-tau-by-size. Which tau should small relations use when tau goes with size? Protocol

Written 2026-12-21, after `studies/sim5-fitted-tau` was run and before any run of this design. Register rows PRG-019 to PRG-021; issue 46.

## 1. Question

sim5 found that the default tau (each relation's own estimate) is not calibrated in small relations, and that one value shared by all relations does better (record C-ALT POOL). In sim5, tau had nothing to do with the size of a relation. In the TPB sheet it does: the pooled moment estimate is .066 in the 25 relations with fewer than 10 rows and .179 in the 10 larger ones. **Which procedure holds up when small relations vary less, or more, than large ones?**

## 2. What was known beforehand

- All sim5 results.
- The two pooled values above. If small relations shared the large relations' tau, a value as low as .066 appeared in none of 4,000 simulated sheets.
- The sheet's own results under REL, POOL, P5, P10 and M5. The shared tau made its intervals too wide (mean z^2 .41; REL .83).
- Nothing about S10, neither simulated nor on the sheet. It was added because of the two pooled values.

## 3. Procedures

REL (the default), POOL and P10 as in sim5, and

- **S10**: relations with fewer than 10 usable rows share one pooled moment estimate made from those relations only; larger relations keep their own.
- TRUE: the true tau, the yardstick.

The cut-off of 10 comes from sim5: REL passed 98% of the deciding cells at 10 rows and 41% at 5.

## 4. Programs

As in sim5 (normal estimates, spread SEs, `data` or `theory` commitment, no shift), with two classes of relations.

- **Mixed layouts.** 4 or 12 small relations of 2, 3 or 5 rows, and 4 large relations of 20 rows. SE base .02 or .08. Tau of (small, large): (.05, .15), (.10, .10) or (.15, .05), the same within a class or varying (uniform from 0 to twice the value). 144 cells.
- **TPB layout.** As in sim5, with tau (small, large) of (.07, .18), (.10, .10) or (.18, .07), equal or varying within a class. 6 cells.

10,000 programs per cell; all procedures score the same programs; seeds fixed by cell.

## 5. Decision rule

A class of relations (small, large) passes in a cell when the coverage of both forecasters lies inside [.925, .975] by at least two Monte Carlo SEs, as in sim5. The skill error is the mean absolute difference from the skill under TRUE.

An alternative **qualifies** when, in comparison with REL,

1. in each of the three tau pairings of the mixed layouts, it passes at least as many cells for small relations and at least as many for large relations;
2. in each of the three pairings, its mean skill error is not larger by more than two Monte Carlo SEs of the difference (taken as the root of the summed squared SEs);
3. in every TPB cell and class, it passes wherever REL passes;
4. over all mixed cells, it passes more cells for small relations.

**Record.**

- **C-ALT**: at least one alternative qualifies. The one with the largest share of passed cells for small relations is proposed; ties go to the smaller skill error.
- **C-LIMIT**: none does. The default stays, with sim5's minimum size as a documented limit.
- **VOID**: TRUE fails a class in any cell.

This record stands beside that of sim5 and does not replace it. If the two propose different procedures, both are reported, and the reason to prefer this one is that its design contains the pattern of the real sheet. A change of default is the maintainer's decision.

## 6. Limits known in advance

Only one large size (20 rows) and two classes. Normal estimates. The TPB sheet suggested the question, so its own results under S10 are an illustration, not evidence.
