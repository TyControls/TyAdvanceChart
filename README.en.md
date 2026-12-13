# TyAdvanceChart

[中文](README.md) · [Download 4.0-alpha1](https://github.com/TyControls/TyAdvanceChart/releases/tag/4.0-alpha1) · [Quick start](#installation) · [Example gallery](#example-gallery) · [API reference](docs/advancechart.md)

[![Lazarus 3.0+](docs/badges/lazarus.svg)](docs/lazarus.en.md) [![Delphi 10.4, 11, 12 and 13](docs/badges/delphi.svg)](delphi/README.md) [![Modified LGPL](docs/badges/license.svg)](COPYING.modifiedLGPL.txt)

**TyAdvanceChart is a native Object Pascal chart control for Lazarus LCL, Delphi VCL and FireMonkey (FMX).**

Assign an Apache ECharts 6.1-style JSON configuration to `TTyAdvanceChart.Option` to draw an interactive chart on a form. The control renders the chart directly, so your application needs no browser, WebView or JavaScript runtime.

## Gallery screenshots

| Framework | Light | Dark |
|:---|:---:|:---:|
| Lazarus<br>**LCL** | [![Lazarus LCL gallery, bar chart in light mode](docs/gallery/advchart/main-light.png)](docs/gallery/advchart/main-light.png) | [![Lazarus LCL gallery, bar chart in dark mode](docs/gallery/advchart/main-dark.png)](docs/gallery/advchart/main-dark.png) |
| Delphi<br>**VCL** | [![Delphi VCL gallery, gradient stacked area chart in light mode](docs/gallery/vcl/main-light.png)](docs/gallery/vcl/main-light.png) | [![Delphi VCL gallery, gradient stacked area chart in dark mode](docs/gallery/vcl/main-dark.png)](docs/gallery/vcl/main-dark.png) |
| Delphi<br>**FMX** | [![Delphi FMX gallery, speed gauge in light mode](docs/gallery/fmx/main-light.png)](docs/gallery/fmx/main-light.png) | [![Delphi FMX gallery, speed gauge in dark mode](docs/gallery/fmx/main-dark.png)](docs/gallery/fmx/main-dark.png) |

Click a screenshot to see it at full size. The LCL gallery switches the theme of the entire window. The VCL and FMX galleries switch the chart colours and keep the surrounding controls in their framework's style.

## Features

- **Charts and data** — Plot lines, bars, pies and candlesticks, or explore graphs, Sankey diagrams, maps and custom series. Organise data with `dataset` and map values to colours and sizes with `visualMap`.
- **Interaction and animation** — Use tooltips, legend filtering, zoom, brushing, timelines and linked charts. Merge changes into an existing chart or trigger an interaction with `dispatchAction`.
- **Appearance and export** — Use TyControls themes, switch between light and dark modes, render on high-DPI displays and save a chart as a PNG.
- **Design time** — Edit and validate `Option` in all three frameworks. Lazarus also offers completion, an option reference tree and editors for series and data.

## Supported environments

| Framework | Tools | Targets |
|---|---|---|
| Lazarus LCL | Lazarus 3.0+, FPC 3.2.2+ | [Windows, Linux and macOS](https://github.com/TyControls/TyControls/blob/main/README.en.md#supported-platforms) |
| Delphi VCL | Delphi 10.4, 11, 12 and 13 | Windows 32-bit and 64-bit |
| Delphi FMX | Delphi 10.4, 11, 12 and 13 | Windows 32-bit and 64-bit |

**Delphi support is in preview.** Scripts build and test Win32 and Win64 with Delphi 10.4.2, 11.3, 12.3 and 13.2; installing in the IDE has been tried by hand in Delphi 13 only, and Win32 has known floating-point differences from Win64. See the [project groups by version](delphi/README.md) and [differences from Lazarus](delphi/README.md#options-themes-and-images).

## Installation

### Lazarus LCL

1. Install `BGRABitmapPack` through the Online Package Manager. Follow the [TyControls quick start](https://github.com/TyControls/TyControls/blob/main/README.en.md#quick-start) to install `tycontrols_dt.lpk`.
2. Open [tyadvancechart_dt.lpk](tyadvancechart_dt.lpk) and select **Use → Install**. Lazarus builds the runtime package as a dependency and restarts the IDE.

[Create a chart in code, customise themes and deploy translations](docs/lazarus.en.md)

### Delphi VCL and FMX

To try the control, open and run [GalleryVcl](examples/delphi/vcl/GalleryVcl.dproj) or [GalleryFMX](examples/delphi/fmx/GalleryFMX.dproj). Both create the chart at runtime. **Install the matching design package before opening a FirstChart form in the designer.**

1. Open the project group for your version of Delphi — [10.4](delphi/packages/10.4/TyAdvanceChart.groupproj), [11](delphi/packages/11/TyAdvanceChart.groupproj), [12](delphi/packages/12/TyAdvanceChart.groupproj) or [13](delphi/packages/13/TyAdvanceChart.groupproj).
2. Select **Release** and the **IDE architecture**. Right-click the group and select **Build All Projects**. A 32-bit IDE needs Win32 design packages even if your application targets Win64.
3. Right-click `dclTyAdvanceChartVcl` or `dclTyAdvanceChartFMX` and choose **Install**. Install both if you use both frameworks. The six runtime packages only need to be built.

Packages go to the standard RAD Studio BPL directories. A project of your own also needs the built units on its search path, which installing does not set: see the [Delphi installation guide](delphi/README.md#install-the-packages).

## Your first chart

Drop `TTyAdvanceChart` from **TyControls Shapes & Charts** onto a form and set its `Name` to `Chart`. Add the following code to the form's `OnCreate` handler. The same configuration works in all three frameworks.

```pascal
Chart.Option :=
  '{"xAxis":{"type":"category","data":["Jan","Feb","Mar"]},' +
  '"yAxis":{"type":"value"},"tooltip":{"trigger":"axis"},' +
  '"series":[{"type":"bar","data":[120,200,150]}]}';
```

Run the application to see three bars. Change `"bar"` to `"line"` to plot the same data as a line. You can also click the ellipsis next to `Option` in the Object Inspector to edit the JSON directly.

## Example gallery

All three frameworks share [one index](examples/assets/gallery/index.json) with 273 entries in 25 categories. You can load 270 configurations. The other three entries explain why they were omitted. Edit options, inspect diagnostics, play sequences and export PNGs in the gallery.

| Framework | Gallery | First chart |
|---|---|---|
| Lazarus LCL | [LCL gallery](examples/lazarus/advchart_example.lpi) | [Pascal example](docs/lazarus.en.md#create-a-chart-in-code) |
| Delphi VCL | [Gallery](examples/delphi/vcl/GalleryVcl.dproj) | [FirstChart](examples/delphi/vcl/FirstChartVcl.dproj) |
| Delphi FMX | [Gallery](examples/delphi/fmx/GalleryFMX.dproj) | [FirstChart](examples/delphi/fmx/FirstChartFMX.dproj) |

The FMX gallery exported these nine charts. Click a chart name to see its JSON configuration.

| [Stacked area](examples/assets/gallery/area-stack-gradient.json)<br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/gallery/charts/area-stack-gradient-dark.png"><img src="docs/gallery/charts/area-stack-gradient-light.png" alt="Stacked area" width="270"></picture> | [Rounded bars](examples/assets/gallery/bar-stack-borderRadius.json)<br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/gallery/charts/bar-stack-borderRadius-dark.png"><img src="docs/gallery/charts/bar-stack-borderRadius-light.png" alt="Rounded bars" width="270"></picture> | [Doughnut](examples/assets/gallery/pie-borderRadius.json)<br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/gallery/charts/pie-borderRadius-dark.png"><img src="docs/gallery/charts/pie-borderRadius-light.png" alt="Doughnut" width="270"></picture> |
|:---:|:---:|:---:|
| [Candlesticks](examples/assets/gallery/candlestick-sh-2015.json)<br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/gallery/charts/candlestick-sh-2015-dark.png"><img src="docs/gallery/charts/candlestick-sh-2015-light.png" alt="Candlesticks" width="270"></picture> | [Radar](examples/assets/gallery/radar.json)<br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/gallery/charts/radar-dark.png"><img src="docs/gallery/charts/radar-light.png" alt="Radar" width="270"></picture> | [Gauge](examples/assets/gallery/gauge-stage.json)<br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/gallery/charts/gauge-stage-dark.png"><img src="docs/gallery/charts/gauge-stage-light.png" alt="Gauge" width="270"></picture> |
| [Graph](examples/assets/gallery/graph.json)<br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/gallery/charts/graph-dark.png"><img src="docs/gallery/charts/graph-light.png" alt="Graph" width="270"></picture> | [Sankey](examples/assets/gallery/sankey-simple.json)<br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/gallery/charts/sankey-simple-dark.png"><img src="docs/gallery/charts/sankey-simple-light.png" alt="Sankey" width="270"></picture> | [Heatmap](examples/assets/gallery/heatmap-cartesian.json)<br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/gallery/charts/heatmap-cartesian-dark.png"><img src="docs/gallery/charts/heatmap-cartesian-light.png" alt="Heatmap" width="270"></picture> |

If you move a gallery executable, put [assets](examples/assets/) beside it. Supply missing `china`, `world` or `HK` maps as `<name>.json` or `<name>.geo.json` in [assets/maps](examples/assets/maps/). See the [example guide](examples/README.md) (in Chinese).

## ECharts compatibility

TyAdvanceChart targets Apache ECharts 6.1. The [comparison tools](tools/advchart-oracle/) run ECharts in Node.js to check layout, colours, events and animation values for the same configuration. Applications using the control do not require Node.js.

`Option` accepts JSON text. To port an example with JavaScript callbacks, register [Pascal methods](docs/advancechart.md#6-函数型选项) and refer to them by `@name`. The Chinese API reference lists [differences from ECharts](docs/advancechart.md#12-与-echarts-的差异) in text measurement, animation and other behaviour.

## Documentation and contributions

- The [API reference](docs/advancechart.md) covers properties, events, maps, images, keyboard navigation and design time. It is in Chinese and uses LCL for platform-specific details.
- The [Lazarus guide](docs/lazarus.en.md) and [Delphi guide](delphi/README.md) cover installation, themes and framework-specific features.
- [Report an issue or suggest a feature](https://github.com/TyControls/TyAdvanceChart/issues) · [Contributing](CONTRIBUTING.en.md) · [Changelog](CHANGELOG.en.md)

## Relationship to TyControls

TyAdvanceChart began as part of [TyControls](https://github.com/TyControls/TyControls). All three frameworks share the chart engine. The LCL control depends on TyControls and BGRABitmap. The Delphi projects include the required [TyControls core units](delphi/core/README.md), so Delphi users can build them without installing Lazarus packages.

## License and credits

TyAdvanceChart uses the [modified LGPL](COPYING.modifiedLGPL.txt). See the [LGPL text](COPYING.LGPL.txt) and the linking exception for details. Thanks to the Apache ECharts and ZRender projects. The [third-party notices](THIRD-PARTY-NOTICES.md) cover the ported code, examples, maps and other third-party materials.
