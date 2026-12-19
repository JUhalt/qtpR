# sim3-defaults

This folder pre-registers six simulation tests of package defaults: SCO-016, CHA-044, CHB-016, REV-056, SIM-012 and SIM-028 of `tools/decision-register.md`. It was frozen on 2026-12-18.

None of the six had been run in full when this folder was committed.

- `PROTOCOL.md` is the joint protocol.
- `FREEZE.md` gives the hashes and the exact commands.
- `RULINGS.md` gives the rulings made before any full run.
- Each `<ID>/` folder holds byte copies of that test's frozen files.

To run one test, follow its section in `FREEZE.md`. Change into `C:/qtpR-sim/work/2026-12-11/defaults/<ID>`, check the hashes, then run `run.R` with `--mode=full --cores=10` and `verdict.R` as written there.

Outputs and logs are written outside the repository, to `C:/qtpR-sim/out-sim3/`.

Every file of this folder is stored byte for byte (`.gitattributes`), so the checksums in `FREEZE.md` can be compared with a checkout on any system.
