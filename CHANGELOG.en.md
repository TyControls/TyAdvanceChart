# Changelog

Notable changes to **TyAdvanceChart** are recorded in this file. Stable versions use `MAJOR.MINOR.PATCH`. Pre-releases include a stage identifier.

> 中文版见 [CHANGELOG.md](CHANGELOG.md)。

## [4.0-alpha1](https://github.com/TyControls/TyAdvanceChart/releases/tag/4.0-alpha1) · 2026-12-13

This first 4.0 pre-release includes the full source and separate Windows x64 downloads for the LCL, VCL and FMX examples.

- Fixed empty project groups in the Delphi IDE. The packages now use RAD Studio's standard BPL directories so the designer can load their runtime dependencies.
- Reduced VCL flicker on mouse movement and added application icons to the Delphi examples.
- Added a [Delphi preview](delphi/README.md) for VCL and FMX on Win32 and Win64, with runtime and design packages, a multiline `Option` editor and a gallery. The verification script checks each version’s package projects. We built and tested them with Delphi 10.4.2, 11.3, 12.3 and 13.2.
- Moved the [example projects](examples/README.md) to `examples/lazarus` and `examples/delphi`. LCL, VCL and FMX share the gallery and data under `examples/assets`. Each animation appears as one entry with multiple steps.
- The chart was split out of TyControls, with its git history, as an independent project.
- On FPC targets whose best real type is the 80-bit `Extended` (32-bit Windows, x86_64 Linux, Intel macOS), the chart's untyped float constants are now Double, as on Win64, so results there move toward Win64's: an all-zero pie and a pie with `roseType: 'area'` now come out as on Win64, and a pie that fills a whole turn no longer takes a second layout pass. On 32-bit Windows a pie with a high `percentPrecision` (about 14 or more) no longer hangs. Win64 is unchanged. Measured with FPC for 32-bit Windows; for x86_64 Linux and Intel macOS read from FPC's assembler, not run.
