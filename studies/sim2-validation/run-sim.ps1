# Runs the validation simulation end to end on this PC and zips the results to share.
#
#   1. Clones the frozen tag of qtpR into a local folder (not OneDrive) and installs it.
#   2. Stage "dev": tests and smoke run (about 10 minutes).
#   3. Stage "full": the confirmatory run (about 5 hours on 10 cores), then the report.
#   4. Zips the report tables, figures and provenance into one file to share.
#
# Usage (PowerShell; the folder must be on a local drive, not synced):
#   .\run-sim.ps1 -Stage dev                # first: about 10 minutes
#   .\run-sim.ps1 -Stage full -Frozen       # after PROTOCOL-AMENDMENT.md is timestamped
#
# -Frozen confirms that PROTOCOL-AMENDMENT.md has been frozen (OSF timestamp, or the tag
# pushed to GitHub). Without it the full stage refuses to start.
param(
  [ValidateSet("dev", "full")] [string] $Stage = "dev",
  [switch] $Frozen,
  [string] $Base = "C:\qtpR-sim",
  [string] $Repo = "$env:USERPROFILE\OneDrive\Documents\Articles\R Packages\qtpR",
  [string] $Tag = "sim2-validation-2026-12-05",
  [string] $RBin = "C:\Program Files\R\R-4.6.2\bin",
  [int] $Workers = 0
)
$ErrorActionPreference = "Stop"
function Stop-Run([string] $msg) { Write-Host "STOPPED: $msg" -ForegroundColor Red; exit 1 }

if ($Base -match "OneDrive|Dropbox|Google Drive|iCloud") { Stop-Run "-Base must not be a synced folder: $Base" }
if (-not (Test-Path "$RBin\Rscript.exe")) { Stop-Run "Rscript.exe not found in $RBin (set -RBin)" }
if ($Stage -eq "full" -and -not $Frozen) {
  Stop-Run "freeze PROTOCOL-AMENDMENT.md first (OSF timestamp or pushed tag $Tag), then rerun with -Frozen"
}

$Src = Join-Path $Base "src"
$Lib = Join-Path $Base "lib"
$Out = Join-Path $Base "out"
New-Item -ItemType Directory -Force $Base, $Lib, $Out | Out-Null
$Log = Join-Path $Base "run-$Stage.log"

# 1. Pinned build: a clean clone of the tag, installed into its own library.
if (-not (Test-Path (Join-Path $Src ".git"))) {
  git clone --quiet --branch $Tag $Repo $Src
  if ($LASTEXITCODE -ne 0) { Stop-Run "git clone of tag $Tag failed" }
  & "$RBin\R.exe" CMD INSTALL --no-test-load "--library=$Lib" $Src *>&1 | Tee-Object -FilePath (Join-Path $Base "install.log")
  if ($LASTEXITCODE -ne 0) { Stop-Run "R CMD INSTALL failed (see install.log)" }
}
$head = (git -C $Src rev-parse HEAD).Trim()
$tagged = (git -C $Src rev-parse "$Tag^{commit}").Trim()
if ($head -ne $tagged) { Stop-Run "$Src is not at tag $Tag; delete $Base\src and $Base\lib and rerun" }
Write-Host "qtpR build: tag $Tag, commit $head"

# 2./3. Run the stage. The optional reviews arm stays off (it fails its own pre-dispatch check).
$runArgs = @("--vanilla", "run-all.R", "--stage", $Stage, "--reviews", "no",
             "--lib", $Lib, "--pkg-src", $Src, "--out-root", $Out)
if ($Workers -gt 0) { $runArgs += @("--workers", "$Workers") }
Push-Location (Join-Path $Src "studies\sim2-validation")
try {
  $t0 = Get-Date
  & "$RBin\Rscript.exe" @runArgs *>&1 | Tee-Object -FilePath $Log
  $status = $LASTEXITCODE
} finally { Pop-Location }
Write-Host ("finished in {0:N1} hours with status {1}; log: {2}" -f ((Get-Date) - $t0).TotalHours, $status, $Log)
if ($status -ne 0) {
  Stop-Run "the run stopped (see $Log). Rerunning the same command resumes; finished cells are kept."
}

# 4. Results to share: report tables, figures, provenance and the log (a few MB; the cell
#    files stay in $Out).
$configs = if ($Stage -eq "dev") { @("check", "smoke") } else { @("full") }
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
