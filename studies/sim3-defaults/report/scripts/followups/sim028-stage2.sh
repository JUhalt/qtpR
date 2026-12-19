#!/usr/bin/env bash
# NOTE added for the joint report (comment only; nothing below was changed):
#   This is a copy of the wrapper that ran SIM-028's stage 2 on 2026-12-19. The original file
#   (md5 fa2266e87a06f5a2ed11d224420c56a8) differs from this copy only by this comment block.
#   HERE names the machine folder that held the wrapper and hashlib.sh while the run was made;
#   in the repository both files sit together in scripts/followups/. The run reads the frozen
#   scripts and the frozen package copy, and writes to C:/qtpR-sim/out-sim3, as FREEZE.md does.
# SIM-028 stage 2, by hand, exactly as FREEZE.md section 6 prescribes ("Follow-up (stage 2)"),
# after verdict.R printed STAGE 2 REQUIRED (exit 2) on 2026-12-19 05:43.
# Hash check before the run and before the verdict; then run.R --stage=2; then verdict.R again.
set -u
HERE="C:/qtpR-sim/work/2026-12-19/followups"
source "$HERE/hashlib.sh"
LOG="$OUT/logs/SIM-028-followup-driver.log"
{
  echo "== SIM-028 stage 2   $(date '+%Y-%m-%d %H:%M:%S')"
  if check_all SIM-028; then echo "  hashes match FREEZE.md (test files and package)"; else echo "  HASH MISMATCH: not run"; echo "DONE status=hash" > "$HERE/sim028-stage2.done"; exit 1; fi
  cd "$WORK/SIM-028" || exit 1
  "$R" run.R --repo=C:/qtpR-sim/freeze/sim3-2026-12-18/pkg --out=C:/qtpR-sim/out-sim3/SIM-028/ --mode=full --stage=2 --cores=10 > C:/qtpR-sim/out-sim3/logs/SIM-028-stage2.log 2>&1
  rs=$?
  echo "  run.R --stage=2 exit status $rs   $(date '+%Y-%m-%d %H:%M:%S')"
  if check_all SIM-028; then echo "  hashes match FREEZE.md before the verdict"; else echo "  HASH MISMATCH before the verdict: verdict not run"; echo "DONE status=hash2 run=$rs" > "$HERE/sim028-stage2.done"; exit 1; fi
  "$R" verdict.R --out=C:/qtpR-sim/out-sim3/SIM-028/ > C:/qtpR-sim/out-sim3/logs/SIM-028-verdict-2.log 2>&1
  vs=$?
  echo "  verdict.R exit status $vs   $(date '+%Y-%m-%d %H:%M:%S')"
  grep -E "^(VERDICT|STAGE 2 REQUIRED|NOT INTERPRETABLE|CONTROL FAILED)" C:/qtpR-sim/out-sim3/logs/SIM-028-verdict-2.log | head -5 | sed 's/^/    /'
  echo "DONE run=$rs verdict=$vs" > "$HERE/sim028-stage2.done"
} >> "$LOG" 2>&1
