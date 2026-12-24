# Simulation studies

Each folder holds one study. The protocols from sim2 on were fixed in a commit before their full run. Those files are frozen: corrections and results go into new files under `report/`. No protocol was registered publicly before its run. Where a frozen file of sim2 says "preregistered", it means this commit.

| Study | Question | What it settled |
|---|---|---|
| [`sim1-trajectory-labels`](sim1-trajectory-labels/PROTOCOL.md) | Can cumulative TQ tell improving from worsening programs? | No. A rule on cumulative TQ called 61% of worsening programs "consistently progressive" |
| [`sim2-validation`](sim2-validation/README.md) | Are the package's scores and tests valid on known truths? | Scores are calibrated with many rows per relation; the revision tests hold their level when samples are independent; the legacy TQ rule labels at chance level. Results in `RESULTS.md` |
| [`sim3-defaults`](sim3-defaults/README.md) | Do six defaults without support hold up? | One verdict per default, in `report/`. Several defaults changed |
| [`sim4-moderator-levels`](sim4-moderator-levels/report/RECORD.md) | May the levels of a moderator be scored as tests of an overall benchmark? | No (record C). The sheet now sets 93 such rows apart. The frozen README of this folder predates the run: see [the correction](sim4-moderator-levels/report/README-CORRECTION.md) |
| [`sim5-fitted-tau`](sim5-fitted-tau/report/RECORD.md) | How many rows does a relation need before the default tau works? | About 10; 20 by the frozen rule. With 2 or 3 rows coverage says nothing. One tau for all relations did better, but see sim6 |
| [`sim6-tau-by-size`](sim6-tau-by-size/report/RECORD.md) | Which tau should small relations use when they vary less, or more, than large ones? | None tested is safe as a default (record C-LIMIT). The default stays and its limit is documented |
| [`sim7-coverage-release`](sim7-coverage-release/report/RECORD.md) | Does the test of the coverage checks (CHA-044 of sim3) hold for the bundled sheet? | Yes, with one more layout in which the check cannot warn. It is a record, not a warrant |
| [`sim8-check-severity`](sim8-check-severity/report/RECORD.md) | Which checks of `qtp_check()` may give a warning again? | By its frozen rule two of seven, each with a new cut-off: `pit_commitment` and `icc_z`. Both stay notes, because later runs found programs of small relations in which chance passes them too often (`pit_commitment`: up to .850, see the record; `icc_z`: sim11). The other five pass their cut-offs by chance too often or miss what they look for |
| [`sim9-coverage-uneven`](sim9-coverage-uneven/report/RECORD.md) | With very uneven SEs, how often do the coverage checks warn by chance? | `coverage_narrow` in .066, `ref_coverage_narrow` in .064 of sound programs, when tau is estimated |
| [`sim10-dependence-test`](sim10-dependence-test/report/RECORD.md) | Does the F test of `icc_z` take a wrong commitment for dependence? | The test of sim8 does, in up to .874 of programs with independent rows. A test on the estimates, which takes no commitment, does not (at most .036; .051 in one layout when every estimate is raised by its SE). It finds dependence as often in the TPB layout (.989 against .990) and a little less often in a small program (.516 against .544) |
| [`sim11-small-relations`](sim11-small-relations/report/RECORD.md) | How many estimates must a relation have for the F test of `icc_z`? | Five. With fewer, chance passes the test in up to .152 of programs with independent rows; with five or more in at most .041. A check afterwards found .05 to .06 with 32 relations of exactly five, and up to .095 when all rows of the founding source are left out, as `qtp()` does by default, so `icc_z` gives at most a note |
| [`sim12-few-samples`](sim12-few-samples/report/RECORD.md) | Do the tests of `qtp_progress()` hold their level when few samples estimate tau? | Not when they take tau as known, as until 0.3.0: they rejected a stable effect in up to .148 of cases with 5 samples and .108 with 10, at a nominal .05. With 5 or more samples, each from its own paper, the tests of 1.0.0 stay at or below .068. They failed in one layout, in which the reviews stated wrong SEs; see sim13. When all members are in the data they lose power: up to .28 with 10 samples, .07 with 20 and .02 with 40 |
| [`sim13-paper-reviews`](sim13-paper-reviews/report/RECORD.md) | The same, when samples share papers and the reviews state right SEs? | Yes with 6 or more papers (at most .074). With 3 papers the stable-effect tests of the CRPS reject in up to .102 |

## Which package version a script needs

Most scripts run with the current package or with the copy that their `FREEZE.md` names. **Four need the package as of commit `98c2d27` or earlier**, because `qtp_compare()` now requires `tau`, and a missing commitment SD is no longer read as 0:

- `sim1-trajectory-labels/run.R`
- `sim1-trajectory-labels/validation.R`
- `sim3-defaults/SCO-016/run.R`
- `sim3-defaults/REV-056/run.R`

To rerun one, use a separate copy, so that your working files stay as they are:

```sh
git worktree add ../qtpR-98c2d27 98c2d27
```

Then run the script from the root of that copy. Their published results came from the versions pinned at the time and are not affected.

`sim5-fitted-tau` and `sim6-tau-by-size` also check the checksum of `inst/extdata/tpb.csv` and stop if it differs. Use commit `556e589` for them, the last one with the sheet they were run on. Since then three rows gained an SE (`data-raw/tpb-corrections-10.csv`).

Paths of the form `C:/qtpR-sim/...` in the frozen files are where the runs were made. Since 2026-12-21 the maintainer keeps that folder at `qtpR-work/evidence/qtpR-sim/`, beside the repository, with the same layout below it. To rerun a script, give it the new path through its options.

## Calculations

[`skill-interval`](skill-interval/README.md) is a calculation without a protocol fixed in advance: which question does the printed 95% interval of the mean skill answer? It is right for the commitments that were scored, and far too narrow for commitments of their kind in general.
