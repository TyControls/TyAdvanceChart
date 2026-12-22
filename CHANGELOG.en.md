# Changelog

Notable changes to **TyAdvanceChart** are recorded in this file. Stable versions use `MAJOR.MINOR.PATCH`. Pre-releases include a stage identifier.

> 中文版见 [CHANGELOG.md](CHANGELOG.md)。

## Unreleased

- A click on a tree node expands or collapses it under a real mouse on Windows, in all three frameworks, and so does anything else that waits for a click on the plot, such as a sunburst sector. The frameworks let go of the mouse just before they report the release; the chart took that for a mouse lost mid-drag and ended the press before judging the click. Lazarus had this too. A mouse that another window takes away mid-press still ends the drag.
- Delphi: the chart takes focus on a left click only where the host set `TabStop := True`, as under Lazarus. VCL never took it on a click; FMX took it on any click, also with `TabStop` False.
- FMX: a repaint asked for inside a paint (a `finished` handler that sets the option) is no longer dropped; `Opacity` applies to the chart; with a `PopupMenu` the chart's `contextmenu` event comes before the menu opens, a press it heard is always followed by its release, and it lets go of the mouse; a drag ends when another window takes the mouse.
- FMX: at 125%, 225% and 250% display scale the chart is no longer drawn below the screen's resolution and stretched. It draws at the next whole scale and FMX scales it down. Drawing at the exact fractional scale is not done.
- An axis declared with `data: []` and a `min` above its `max` is turned round again, as before 4.0-alpha1.
- The Delphi guide says what was tried by hand and what only by script, how to put the units on a new project's search path, and that the chart does not follow VCL Styles or an FMX StyleBook by itself.
- Lazarus example gallery: when the category tabs do not fit, the strip has an arrow at each end and a button at its right end that lists every category, and the mouse wheel scrolls it. Before, the tabs that did not fit folded onto a second row, which the strip's height cut off, so they could not be clicked.
- Lazarus example gallery: the example list, the option editor and the notes under the chart have splitters between them and can be dragged to size. When the window changes size, these panes keep their share of it; before, only the chart followed. The window is at least 760×480.
- A `lines` series takes its colours from a visualMap: the colour, the opacity and the other channels, under a row's own `lineStyle`, and not for a row with `visualMap: false`. The effect symbol, the end symbols and the tooltip's marker follow the line. Before, every line had the series' colour. A `large` series is left alone, as in ECharts.
- A `lineStyle.opacity` that is not a number on a `lines` series no longer raises a floating point exception; the line is drawn at 1.
- The Lazarus example gallery is fully in Chinese again under a Chinese locale. It shipped 31 of the chart's 182 strings, so some notes were in English, and the Save PNG button and the title bar had no translation of their own.

## [4.0-alpha1](https://github.com/TyControls/TyAdvanceChart/releases/tag/4.0-alpha1) · 2026-12-13

This first 4.0 pre-release includes the full source and separate Windows x64 downloads for the LCL, VCL and FMX examples.

- Added a [Delphi preview](delphi/README.md) for VCL and FMX on Win32 and Win64, with runtime and design packages, a multiline `Option` editor and a gallery. The packages use RAD Studio's standard BPL directories, and the examples carry application icons. The verification script builds and tests each version’s package projects with Delphi 10.4.2, 11.3, 12.3 and 13.2; installing in the IDE was tried by hand in Delphi 13 only.
- Moved the [example projects](examples/README.md) to `examples/lazarus` and `examples/delphi`. LCL, VCL and FMX share the gallery and data under `examples/assets`. Each animation appears as one entry with multiple steps.
- The chart was split out of TyControls, with its git history, as an independent project.
- On FPC targets whose best real type is the 80-bit `Extended` (32-bit Windows, x86_64 Linux, Intel macOS), the chart's untyped float constants are now Double, as on Win64, so results there move toward Win64's: an all-zero pie and a pie with `roseType: 'area'` now come out as on Win64, and a pie that fills a whole turn no longer takes a second layout pass. On 32-bit Windows a pie with a high `percentPrecision` (about 14 or more) no longer hangs. Win64 is unchanged. Measured with FPC for 32-bit Windows; for x86_64 Linux and Intel macOS read from FPC's assembler, not run.
