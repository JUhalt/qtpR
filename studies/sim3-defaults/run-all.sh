#!/usr/bin/env bash
# run-all.sh -- the six stage-1 full runs of studies/sim3-defaults, one after another (2026-12-18).
#
#   bash run-all.sh              run them (about 15 h; start it in a terminal that stays open)
#   DRY_RUN=1 bash run-all.sh    check the hashes and print the commands; run and write nothing
#
# Order (the critic's, SIM-028 last): CHB-016, CHA-044, REV-056, SIM-012, SCO-016, SIM-028.
# For each test:
#   1. check the md5 of its frozen files in C:/qtpR-sim/work/2026-12-11/defaults/<ID>/ and of the
#      package files of the frozen copy (tpb.csv included) against FREEZE.md (values below); on any
#      difference the test is skipped;
#   2. run.R --mode=full --cores=10 from the test folder, log C:/qtpR-sim/out-sim3/logs/<ID>-run.log;
#   3. check the same hashes again; on any difference verdict.R is not run;
#   4. REV-056 only: crosscheck.R (validity gate 5), log <ID>-crosscheck.log;
#   5. verdict.R exactly as FREEZE.md writes it, log <ID>-verdict.log.
# It never runs a follow-up (further blocks, reseed, stage 2, follow-up). Those are run by hand from
# FREEZE.md after reading the printed VERDICT line. It goes on to the next test whatever happened,
# and prints one line per test at the end (also written to logs/run-all-summary.txt).
# Run outputs are resumable: if this driver is started again, run.R skips finished cells.

set -u
trap '' HUP

R="C:/Program Files/R/R-4.6.2/bin/Rscript.exe"
WORK="C:/qtpR-sim/work/2026-12-11/defaults"
REPO="C:/qtpR-sim/freeze/sim3-2026-12-18/pkg"
OUT="C:/qtpR-sim/out-sim3"
LOGS="$OUT/logs"
DRY="${DRY_RUN:-0}"
ORDER="CHB-016 CHA-044 REV-056 SIM-012 SCO-016 SIM-028"

# md5 of the frozen files of each test (FREEZE.md, sections 1-6): "md5 relative-path" per line
frozen_files() {
  case "$1" in
    CHB-016) cat <<'EOF'
580d5d7a5147a8fc73fd9bc3e832fcac protocol.md
36f78def8763f81385b7d5f18bbbc2b8 run.R
974a5bbfeb676e8b3a727b8f0130558f verdict.R
01e0f1ab46551b0f9523a7d50076e9a0 crosscheck.R
EOF
    ;;
    CHA-044) cat <<'EOF'
a81657d602579eef51ef5ece5e19bd9d protocol.md
f8fb704194160d4891e28ef806397e58 run.R
9e4edacc9c8df9996f43f9b9917589ab verdict.R
84c29af49c95f6d91e03d3682f1e6587 checks/crosscheck.R
EOF
    ;;
    REV-056) cat <<'EOF'
9c2ba000c5528e43a1d210e7def80071 protocol.md
07489930e8d731d0bd37a6235610fd45 run.R
dc6af9690f761fa4b7f51c5a9febf7a7 verdict.R
f3aac61393193b28cf95a1862412e605 crosscheck.R
e4ef0275c6cbacf349ee6a013e230d5a reversal-table.R
EOF
    ;;
    SIM-012) cat <<'EOF'
dfc5710b02fc2d93abca0eddef3f0373 protocol.md
ba5e981c039ee762a279d3fde419fd61 run.R
fbbe0a7ccc852dc568c66346ee5fe2e9 verdict.R
a65889614766584b74319442274b078e crosscheck.R
EOF
    ;;
    SCO-016) cat <<'EOF'
275e5ed2a5cb2d24fe2649954e6fff55 protocol.md
b8e77f78fba21363d135cd8fdb5aea7e run.R
68fb7ea55a3103d63e9a70f03680715b verdict.R
aa93b2604a078566630a341145637a63 crosscheck.R
0e687d9c0e1bb7c4ed55ab1e3022cdfe FREEZE.txt
EOF
    ;;
    SIM-028) cat <<'EOF'
8ebff93b7c935cb81f34851253a38cd8 protocol.md
bb391e0473d87a91589d3a96d9a83f9b run.R
62f982c076446050f2f0ab9b55fcd2d3 verdict.R
7ce5f44434c4b31acf8f4f4b5100e60f crosscheck.R
EOF
    ;;
  esac
}

# md5 of the package files of the frozen copy (FREEZE.md, section 7)
package_files() {
  cat <<'EOF'
956e15dd41fb416e2cd1e1fe9826dd84 DESCRIPTION
f3cc19568a355fa7dbbee0f275313cbe NAMESPACE
712943f1407979d6cf5dc97d5f955787 inst/extdata/tpb.csv
be0d9ebb2fd5c0b2a393ca3165b1be3b R/accuracy.R
3724dffe2e88218940d3ea4cbee7f927 R/check-print.R
1789cae8cd67c9bd56203754c11f6476 R/check.R
ab75b552270538379ebeb46d7b626e85 R/checkpoints.R
754320e69b2f29146957821cd260c508 R/convert.R
da2bb377d12b87b24c92998a06f0fa43 R/decompose.R
05e421557080515a1dbd69ff24ef2b97 R/program.R
eebca6ce5f2112d6f05a782f61e66b98 R/progress.R
f6ba46f696550874a0245a06ebd4e733 R/qtp.R
f13495f2f6b0d69b2d91ec23eed565cd R/qtpR-package.R
a35679bc231654148a97dca3c6bd1238 R/review-methods.R
56156925710783a84764f1bd3bf6927a R/reviews.R
0df721e18b09ed3d24fa59dceacd4011 R/samples.R
9d0f858380f8eb5caf2c8a353e9e3d39 R/simulate-reviews.R
0180ee38ebeee1532bf5a39374b9c0c7 R/tau-methods.R
3eada543400fd41050216106c5c64e75 R/versions.R
45d3c5aadaaab406c99bdfdcfe721722 R/workflow.R
EOF
}

# check_list <base folder>: reads "md5 path" lines; prints each mismatch; status 0 only if all match
check_list() {
  local base=$1 want rel got bad=0
  while read -r want rel; do
    [ -z "$want" ] && continue
    if [ ! -f "$base/$rel" ]; then
      echo "    MISSING  $base/$rel"; bad=1; continue
    fi
    got=$(md5sum "$base/$rel" | cut -d' ' -f1)
    if [ "$got" != "$want" ]; then
      echo "    DIFFERS  $base/$rel: md5 $got, FREEZE.md $want"; bad=1
    fi
  done
  return $bad
}

# the package must also hold exactly the R files listed (no new or missing file under R/)
check_r_list() {
  local listed present
  listed=$(package_files | awk '$2 ~ /^R\// {print $2}' | sort)
  present=$(cd "$REPO" && ls R/*.R 2>/dev/null | sort)
  if [ "$listed" != "$present" ]; then
    echo "    the files under $REPO/R differ from FREEZE.md's list"; return 1
  fi
  return 0
}

check_all() {   # check_all <ID>
  local ok=0
  frozen_files "$1" | check_list "$WORK/$1" || ok=1
  package_files | check_list "$REPO" || ok=1
  check_r_list || ok=1
  return $ok
}

# run_logged <log> <command...>: run (or, in a dry run, print) a command; return its status
run_logged() {
  local log=$1; shift
  if [ "$DRY" = "1" ]; then
    printf '    DRY RUN: (cd %s &&' "$PWD_T"; printf ' %q' "$@"; printf ') > %s 2>&1\n' "$log"
    return 0
  fi
  ( cd "$PWD_T" && "$@" ) > "$log" 2>&1
}

stamp() { date '+%Y-%m-%d %H:%M:%S'; }
hms() { local s=$1; printf '%d:%02d:%02d' $((s / 3600)) $((s % 3600 / 60)) $((s % 60)); }

if [ "$DRY" = "1" ]; then
  echo "DRY RUN: hashes are checked; nothing is run and nothing is written."
else
  mkdir -p "$LOGS" || { echo "cannot create $LOGS"; exit 1; }
  if ! mkdir "$LOGS/run-all.lock" 2>/dev/null; then
    echo "$LOGS/run-all.lock exists: another run-all.sh is running (or one was killed; remove the folder by hand)."
    exit 1
  fi
  trap 'rmdir "$LOGS/run-all.lock" 2>/dev/null' EXIT
fi

declare -A RUN_ST VER_ST WALL
for id in $ORDER; do
  echo
  echo "== $id   $(stamp)"
  RUN_ST[$id]="-"; VER_ST[$id]="-"; WALL[$id]="-"
  PWD_T="$WORK/$id"
  if ! check_all "$id"; then
    echo "  SKIPPED: a frozen file differs from FREEZE.md (listed above). Nothing was run for $id."
    RUN_ST[$id]="skipped"; VER_ST[$id]="skipped"
    continue
  fi
  echo "  hashes match FREEZE.md (test files and package)"
  t0=$(date +%s)
  run_logged "$LOGS/$id-run.log" "$R" run.R "--repo=$REPO" "--out=$OUT/$id/" --mode=full --cores=10
  RUN_ST[$id]=$?
  [ "$DRY" = "1" ] && RUN_ST[$id]="dry"
  echo "  run.R exit status ${RUN_ST[$id]}   $(stamp)"
  if ! check_all "$id"; then
    echo "  a frozen file changed during the run (listed above): verdict.R is NOT run for $id."
    VER_ST[$id]="not run (hash changed)"
    WALL[$id]=$(hms $(( $(date +%s) - t0 )))
    continue
  fi
  if [ "$id" = "REV-056" ]; then
    run_logged "$LOGS/$id-crosscheck.log" "$R" crosscheck.R "--out=$OUT/$id/"
    echo "  crosscheck.R exit status $?   $(stamp)"
  fi
  run_logged "$LOGS/$id-verdict.log" "$R" verdict.R "--out=$OUT/$id/"
  VER_ST[$id]=$?
  [ "$DRY" = "1" ] && VER_ST[$id]="dry"
  WALL[$id]=$(hms $(( $(date +%s) - t0 )))
  echo "  verdict.R exit status ${VER_ST[$id]}   $(stamp)"
  if [ "$DRY" != "1" ]; then
    grep -m 3 "VERDICT" "$LOGS/$id-verdict.log" 2>/dev/null | sed 's/^/    /'
  fi
done

summary() {
  echo "Summary $(stamp)  (exit statuses; read each verdict log, not the status: 2 and 3 mean different things per test)"
  printf '%-8s %-10s %-24s %s\n' "test" "run.R" "verdict.R" "wall time (run to verdict)"
  for id in $ORDER; do printf '%-8s %-10s %-24s %s\n' "$id" "${RUN_ST[$id]}" "${VER_ST[$id]}" "${WALL[$id]}"; done
}
echo
if [ "$DRY" = "1" ]; then summary; else summary | tee "$LOGS/run-all-summary.txt"; fi
