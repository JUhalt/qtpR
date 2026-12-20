#!/bin/sh
# Rule-5 rerun of CHB-016 and CHA-044 on the release sheet (md5 2c77c69f21412861083a8e4d2a231774),
# in the frozen order (FREEZE.md section 8): CHB-016, then CHA-044. Each test: the common check
# (scripts and every package file against scripts.md5 and pkg.md5), run.R, the check again,
# then verdict.R only if nothing changed. Commands as FREEZE.md sections 1-2, with the rerun
# folders: scripts in C:/qtpR-sim/work/2026-12-20/rule5/<ID>/, package
# C:/qtpR-sim/work/2026-12-20/rule5/pkg, output C:/qtpR-sim/out-rule5/<ID>/.
W=C:/qtpR-sim/work/2026-12-20/rule5
R="C:/Program Files/R/R-4.6.2/bin/Rscript.exe"
OUT=C:/qtpR-sim/out-rule5
LOGS=$OUT/logs
mkdir -p "$LOGS"
check() { (cd "$W" && md5sum -c --quiet scripts.md5) && (cd "$W/pkg" && md5sum -c --quiet "$W/pkg.md5"); }
for id in CHB-016 CHA-044; do
  echo "$id start $(date -u +%FT%TZ)"
  if ! check; then echo "$id: common check FAILED before the run; stopping"; exit 1; fi
  (cd "$W/$id" && "$R" run.R --repo=$W/pkg --out=$OUT/$id/ --mode=full --cores=10 > "$LOGS/$id-run.log" 2>&1)
  echo "$id run.R exit $? $(date -u +%FT%TZ)"
  if ! check; then echo "$id: a file changed during the run; verdict.R NOT run"; continue; fi
  (cd "$W/$id" && "$R" verdict.R --out=$OUT/$id/ > "$LOGS/$id-verdict.log" 2>&1)
  echo "$id verdict.R exit $? $(date -u +%FT%TZ)"
  grep -m 3 "VERDICT" "$LOGS/$id-verdict.log" | sed 's/^/    /'
done
echo "done $(date -u +%FT%TZ)"
