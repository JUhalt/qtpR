# Simulation studies

Each folder holds one study. The protocols of sim2 to sim5 were fixed in a commit before their full run. Those files are frozen: corrections and results go into new files under `report/`.

| Study | Question | What it settled |
|---|---|---|
| [`sim1-trajectory-labels`](sim1-trajectory-labels/PROTOCOL.md) | Can cumulative TQ tell improving from worsening programs? | No. A rule on cumulative TQ called 61% of worsening programs "consistently progressive" |
| [`sim2-validation`](sim2-validation/README.md) | Are the package's scores and tests valid on known truths? | Scores are calibrated with many rows per relation; the revision tests hold their level when samples are independent; the legacy TQ rule labels at chance level. Results in `RESULTS.md` |
| [`sim3-defaults`](sim3-defaults/README.md) | Do six defaults without support hold up? | One verdict per default, in `report/`. Several defaults changed |
| [`sim4-moderator-levels`](sim4-moderator-levels/report/RECORD.md) | May the levels of a moderator be scored as tests of an overall benchmark? | No (record C). The sheet now sets 93 such rows apart. The frozen README of this folder predates the run: see [the correction](sim4-moderator-levels/report/README-CORRECTION.md) |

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
