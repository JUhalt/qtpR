# Runs the validation simulation end to end on this PC and zips the results to share.
#
#   1. Clones the frozen tag of qtpR into a local folder (not OneDrive) and installs it.
#   2. Stage "dev": tests and smoke run (about 10 minutes).
#   3. Stage "full": the confirmatory run (about 5 hours on 10 cores), then the report.
#   4. Zips the report tables, figures and provenance into one file to share.
#
# Supplementary reviews arm (SUPPLEMENT-REVIEWS-ARM.md; studies rv2b and rv2c, run after the
# core run, from the reviews tag, into its own folders):
#   5. Stage "reviews-dev": tests, check and smoke of rv2b and rv2c (about 12-20 minutes).
#   6. Stage "reviews": the supplementary run at config/full.R sizes, then the report.
#
# Usage (PowerShell; the folder must be on a local drive, not synced):
#   .\run-sim.ps1 -Stage dev                # first: about 10 minutes
#   .\run-sim.ps1 -Stage full -Frozen       # after PROTOCOL-AMENDMENT.md is timestamped
#   .\run-sim.ps1 -Stage reviews-dev        # after the core run; about 12-20 minutes
#   .\run-sim.ps1 -Stage reviews -Frozen    # after SUPPLEMENT-REVIEWS-ARM.md is tagged
#
# -Frozen confirms that the plan of the stage has been frozen (PROTOCOL-AMENDMENT.md for
# "full", SUPPLEMENT-REVIEWS-ARM.md for "reviews": OSF timestamp, or the tag pushed to
# GitHub). Without it those stages refuse to start.
#
# -Tag defaults to sim2-validation-2026-12-05 for the core stages and to
# sim2-reviews-2026-12-05 for the reviews stages. Both tags name the same frozen
# commit (SUPPLEMENT-REVIEWS-ARM.md, section 1). The two tags get separate
# clones and libraries (src/lib and src-reviews/lib-reviews) and separate output roots
# (out and out-reviews), so the supplementary run never mixes with the core run.
param(
  [ValidateSet("dev", "full", "reviews-dev", "reviews")] [string] $Stage = "dev",
  [switch] $Frozen,
  [string] $Base = "C:\qtpR-sim",
  [string] $Repo = "$env:USERPROFILE\OneDrive\Documents\Articles\R Packages\qtpR",
  [string] $Tag = "",
  [string] $RBin = "C:\Program Files\R\R-4.6.2\bin",
  [int] $Workers = 0
)
$ErrorActionPreference = "Stop"
function Stop-Run([string] $msg) { Write-Host "STOPPED: $msg" -ForegroundColor Red; exit 1 }

# Runs a native program, shows its output and copies it to a log. Windows PowerShell 5.1
# turns every line a native program writes to stderr into a terminating error under
# "Stop", and R writes its messages to stderr, so the program runs under "Continue" and
# its stderr lines are passed on as plain text. The exit code is left in $LASTEXITCODE.
function Invoke-Logged([string] $Exe, [string[]] $ArgList, [string] $LogFile) {
  $saved = $ErrorActionPreference
  $ErrorActionPreference = "Continue"
  try { & $Exe @ArgList *>&1 | ForEach-Object { "$_" } | Tee-Object -FilePath $LogFile }
  finally { $ErrorActionPreference = $saved }
}

$Reviews = $Stage -like "reviews*"
if (-not $Tag) {
  $Tag = if ($Reviews) { "sim2-reviews-2026-12-05" } else { "sim2-validation-2026-12-05" }
}
if ($Base -match "OneDrive|Dropbox|Google Drive|iCloud") { Stop-Run "-Base must not be a synced folder: $Base" }
if (-not (Test-Path "$RBin\Rscript.exe")) { Stop-Run "Rscript.exe not found in $RBin (set -RBin)" }
if ($Stage -eq "full" -and -not $Frozen) {
  Stop-Run "freeze PROTOCOL-AMENDMENT.md first (OSF timestamp or pushed tag $Tag), then rerun with -Frozen"
}
if ($Stage -eq "reviews" -and -not $Frozen) {
  Stop-Run "freeze SUPPLEMENT-REVIEWS-ARM.md first (OSF timestamp or pushed tag $Tag), then rerun with -Frozen"
}

$sfx = if ($Reviews) { "-reviews" } else { "" }
$Src = Join-Path $Base "src$sfx"
$Lib = Join-Path $Base "lib$sfx"
$Out = Join-Path $Base "out$sfx"
New-Item -ItemType Directory -Force $Base, $Lib, $Out | Out-Null
$Log = Join-Path $Base "run-$Stage.log"

# 1. Pinned build: a clean clone of the tag, installed into its own library.
if (-not (Test-Path (Join-Path $Src ".git"))) {
  Invoke-Logged "git" @("clone", "--quiet", "--branch", $Tag, $Repo, $Src) (Join-Path $Base "clone$sfx.log")
  if ($LASTEXITCODE -ne 0) { Stop-Run "git clone of tag $Tag failed (see clone$sfx.log)" }
  Invoke-Logged "$RBin\R.exe" @("CMD", "INSTALL", "--no-test-load", "--library=$Lib", $Src) (Join-Path $Base "install$sfx.log")
  if ($LASTEXITCODE -ne 0) { Stop-Run "R CMD INSTALL failed (see install$sfx.log)" }
}
$head = (git -C $Src rev-parse HEAD).Trim()
$tagged = (git -C $Src rev-parse "$Tag^{commit}").Trim()
if ($head -ne $tagged) { Stop-Run "$Src is not at tag $Tag; delete $Src and $Lib and rerun" }
Write-Host "qtpR build: tag $Tag, commit $head"

# 2./3./5./6. Run the stage. The core stages keep the reviews arm off; the reviews stages run
# only the reviews arm (rv2b, rv2c), with the same configurations (check and smoke, or full).
$runStage = switch ($Stage) { "reviews-dev" { "dev" } "reviews" { "full" } default { $Stage } }
$runArgs = @("--vanilla", "run-all.R", "--stage", $runStage, "--lib", $Lib, "--pkg-src", $Src, "--out-root", $Out)
if ($Reviews) { $runArgs += @("--study", "rv2b,rv2c", "--reviews", "yes") } else { $runArgs += @("--reviews", "no") }
if ($Workers -gt 0) { $runArgs += @("--workers", "$Workers") }
Push-Location (Join-Path $Src "studies\sim2-validation")
try {
  $t0 = Get-Date
  Invoke-Logged "$RBin\Rscript.exe" $runArgs $Log
  $status = $LASTEXITCODE
} finally { Pop-Location }
Write-Host ("finished in {0:N1} hours with status {1}; log: {2}" -f ((Get-Date) - $t0).TotalHours, $status, $Log)
if ($status -ne 0) {
  Stop-Run "the run stopped (see $Log). Rerunning the same command resumes; finished cells are kept."
}

# 4. Results to share: report tables, figures, provenance and the log (a few MB; the cell
#    files stay in $Out).
$configs = if ($runStage -eq "dev") { @("check", "smoke") } else { @("full") }
$share = Join-Path $Base "share-$Stage"
if (Test-Path $share) { Remove-Item -Recurse -Force $share }
New-Item -ItemType Directory -Force $share | Out-Null
Copy-Item $Log $share
foreach ($c in $configs) {
  foreach ($d in @("tables", "figures")) {
    $p = Join-Path $Out "$c\$d"
    if (Test-Path $p) {
      New-Item -ItemType Directory -Force (Join-Path $share $c) | Out-Null
      Copy-Item -Recurse $p (Join-Path $share $c)
    }
  }
}
$zip = Join-Path $Base "sim2-validation-$Stage-results.zip"
Compress-Archive -Path (Join-Path $share "*") -DestinationPath $zip -Force
Write-Host "Share this file: $zip" -ForegroundColor Green
