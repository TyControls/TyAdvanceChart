# TyAdvanceChart

`TTyAdvanceChart` is a chart control for Lazarus that draws the way Apache ECharts 6.1 does. Its configuration is an ECharts option, written as JSON text in the `Option` property.

It is an add-on package for [TyControls](https://github.com/ACTom/TyControls): it is drawn with BGRABitmap, and its axes, text and tooltips follow the TyControls theme.

**Delphi preview** provides Windows VCL and FMX projects for Delphi 10.4, 11, 12 and 13. We built the packages and examples and tested the controls on Win32 and Win64 with Delphi 10.4.2, 11.3, 12.3 and 13.2. Build the [VCL example](examples/delphi/vcl/FirstChartVcl.dproj) or [FMX example](examples/delphi/fmx/FirstChartFMX.dproj) from the command line. [Install the design packages](delphi/README.md#install-the-packages) before opening the example forms in the IDE.

> **中文:** [README.md](README.md) · **Changelog:** [CHANGELOG.en.md](CHANGELOG.en.md)

![An ECharts-style chart](docs/images/advchart.png)

| Light | Dark |
|---|---|
| ![Light](docs/gallery/advchart/main-light.png) | ![Dark](docs/gallery/advchart/main-dark.png) |

---

## Features

- **ECharts options work as they are**: the ECharts option reference, the official examples and answers found online all apply.
- **Series**: line, bar, pie, scatter, effect scatter, candlestick, boxplot, heatmap, radar, gauge, funnel, pictorial bar, theme river, parallel, graph, chord, tree, treemap, sunburst, sankey, map, lines and custom series.
- **Components**: title, legend, tooltip, axis pointer, dataZoom, visualMap, toolbox, brush, timeline, graphic, dataset, markers, calendar, matrix, thumbnail and the aria description.
- **ECharts behaviour**: animation, merged updates, dispatchAction, events, connect and image export.
- **Checked item by item**: the same option runs in the real ECharts 6.1 under node; its layout, colours, events and animation values are compared with this control's.
- **Themed**: the chart follows TyControls' themes, skins and light/dark modes; colours and font sizes written in the option win.
- **HiDPI**: drawn in device pixels, and laid out again when the form moves to a display with another PPI.
- **Design time**: an option editor (syntax highlighting, completion from the option reference, the reference tree, live diagnostics) and a series and data editor.
- **English and Chinese UI**, translated with gettext `.po` files.

---

## Dependencies and versions

- Install TyControls first, then this project's packages.
- Until TyControls releases 4.0, this project depends on TyControls' `main` branch.
- When TyControls 4.0 is out, this project depends on TyControls 4.0 and releases its own 4.0, its first formal release.
- After that, this project's minor versions are its own, but it stays compatible with the latest stable TyControls.
- There is no formal release of this project before TyControls 4.0; its version stays 3.99.0 until then.

The other requirements are the same as TyControls': Lazarus 3.0+, FPC 3.2.2+ and BGRABitmap (the OPM package `BGRABitmapPack`). The supported platforms and widgetsets are the same as TyControls' too; see its [README](https://github.com/ACTom/TyControls/blob/main/README.en.md#supported-platforms).

---

## Installation

**1. Install TyControls**

Take TyControls' `main` branch and install `tycontrols_dt.lpk` as its README's "Quick start" describes.

**2. Install this project's two packages**

| Package | Contents |
|---|---|
| `tyadvancechart.lpk` | Runtime package: the control |
| `tyadvancechart_dt.lpk` | Design-time package: component registration, palette icon, option editor, series and data editor |

Open `tyadvancechart_dt.lpk` in Lazarus and click **Use → Install**; the IDE rebuilds and restarts. The runtime package `tyadvancechart.lpk` installs with it as a dependency.

**3. Use it**

`TTyAdvanceChart` is on the `TyControls Shapes & Charts` page of the component palette. Drop it on a form and click the "..." of `Option` in the Object Inspector to write the configuration.

Or create it in code:

```pascal
uses tyControls.AdvanceChart;

var
  Chart: TTyAdvanceChart;
begin
  Chart := TTyAdvanceChart.Create(Self);
  Chart.Parent := Self;  // on a TTyForm, put it on Surface
  Chart.Align := alClient;
  Chart.Option :=
    '{' +
    '  xAxis: { type: "category", data: ["Jan", "Feb", "Mar"] },' +
    '  yAxis: { type: "value" },' +
    '  tooltip: { trigger: "axis" },' +
    '  series: [{ type: "bar", data: [120, 200, 150] }]' +
    '}';
end;
```

---

## Example

All three frameworks share [one gallery index](examples/assets/gallery/index.json) with 273 entries in 25 categories.
The browsers load 270 options and explain the other three entries. Browse by category, edit the option,
inspect diagnostics, play sequences, change themes and export PNG files.

| Framework | Full gallery | First chart |
|---|---|---|
| Lazarus | [advchart_example.lpi](examples/lazarus/advchart_example.lpi) | [Code sample](#installation) |
| Delphi VCL | [GalleryVcl.dproj](examples/delphi/vcl/GalleryVcl.dproj) | [FirstChartVcl.dproj](examples/delphi/vcl/FirstChartVcl.dproj) |
| Delphi FMX | [GalleryFMX.dproj](examples/delphi/fmx/GalleryFMX.dproj) | [FirstChartFMX.dproj](examples/delphi/fmx/FirstChartFMX.dproj) |

With the Lazarus packages installed, run `lazbuild examples/lazarus/advchart_example.lpi`.
Delphi projects include their source search paths. See [Delphi build instructions](delphi/README.md).

The example ships only maps without national borders: the USA, Switzerland, Iceland and three SVG maps. The few examples that ask for the `china`, `world` or `HK` map say the map is missing; save a file under that name in `examples/assets/maps/` and the example uses it.

---

## Documentation

| Document | Contents |
|---|---|
| [docs/advancechart.md](docs/advancechart.md) | API reference, in Chinese: usage, properties, events, function-valued options, images and maps, keyboard and accessibility, design time, HiDPI |
| [Differences from ECharts](docs/advancechart.md#12-与-echarts-的差异) | Section 12 of the same document |
| [CHANGELOG.en.md](CHANGELOG.en.md) | Changelog |
| [CONTRIBUTING.en.md](CONTRIBUTING.en.md) | Reporting problems, contributing code |
| [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) | Licences of third-party material |

---

## Themes

- The chart's tokens and theme keys are in `themes/advchart.tycss`.
- At start-up the package registers these styles in the base layer of the TyControls themes, so every built-in theme and skin carries them.
- Your own theme can override these tokens and keys the same way as for any other TyControls control.

The TyControls theme builder (`tools/themebuilder`) is a separate program and does not link this project. To make it know the chart's tokens and theme keys, either:

- copy `themes/advchart.tycss` into the `addons\` folder next to the theme builder's executable; it loads at the next start;
- or choose **Load add-on styles…** in the theme builder's **File** menu and pick `themes/advchart.tycss`.

---

## UI language

The chart has a translation catalogue of its own, separate from TyControls'. Add one line at start-up:

```pascal
uses ..., LCLTranslator;

SetDefaultLang('', LangDir);                                                        // your app
TranslateUnitResourceStringsEx('', LangDir, 'tycontrols', 'tyControls.StrConsts');  // TyControls
TranslateUnitResourceStringsEx('', LangDir, 'tycontrols_advancechart',
  'tyControls.AdvanceChart.StrConsts');                                             // the chart
```

To deploy:

- Rename `languages/tycontrols.advancechart.strconsts.<lang>.po` to `tycontrols_advancechart.<lang>.po`.
- Put it in the same `languages/` folder as TyControls' `tycontrols.<lang>.po` and your app's own `.po` files.
- The third argument must be `'tycontrols_advancechart'`, with no dot: LCL strips everything after a dot as an extension.
- The fourth argument is the real unit name, `tyControls.AdvanceChart.StrConsts`.

Full example: [examples/lazarus/advchart_example.lpr](examples/lazarus/advchart_example.lpr).

---

## Contributing

Report problems and ideas on [GitHub](https://github.com/TyControls/TyAdvanceChart/issues); see [CONTRIBUTING.en.md](CONTRIBUTING.en.md).

---

## License

Modified LGPL, the same license as TyControls, the FPC RTL, LCL and BGRABitmap: you may statically link the chart into closed-source commercial applications; modifications to this project's own source must be released under the same license.

Full terms: [COPYING.modifiedLGPL.txt](COPYING.modifiedLGPL.txt) and [COPYING.LGPL.txt](COPYING.LGPL.txt). The licences of the ECharts and ZRender code the chart is ported from, and of the ECharts example configurations, the maps and the d3-geo port in the example, are in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
