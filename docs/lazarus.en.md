# TTyAdvanceChart for Lazarus

[Project overview](../README.en.md) · [中文](lazarus.md) · [Delphi installation](../delphi/README.md)

## Installation

1. Use Lazarus 3.0 or later with FPC 3.2.2 or later. Install `BGRABitmapPack` through the Online Package Manager (OPM).
2. Follow the [TyControls quick start](https://github.com/TyControls/TyControls/blob/main/README.en.md#quick-start) to install `tycontrols_dt.lpk`. Let Lazarus rebuild and restart.
3. Open [tyadvancechart_dt.lpk](../tyadvancechart_dt.lpk) and choose **Use → Install**. Lazarus builds the runtime package [tyadvancechart.lpk](../tyadvancechart.lpk) as a dependency.
4. After the restart, drop `TTyAdvanceChart` from **TyControls Shapes & Charts** onto a form. Click the ellipsis next to `Option` in the Object Inspector to enter a chart configuration.

Open and run [advchart_example.lpi](../examples/lazarus/advchart_example.lpi) to explore the gallery. You can also run `lazbuild examples/lazarus/advchart_example.lpi` from the repository root. If you move the executable, put the shared [assets](../examples/assets/) directory next to it.

## Create a chart in code

Add `Controls` and `tyControls.AdvanceChart` to the form unit's `uses` clause. The following example uses a regular `TForm`. On a `TTyForm`, set `Chart.Parent` to `Surface`.

```pascal
procedure TForm1.FormCreate(Sender: TObject);
var
  Chart: TTyAdvanceChart;
begin
  Chart := TTyAdvanceChart.Create(Self);
  Chart.Parent := Self;
  Chart.Align := alClient;
  Chart.Option :=
    '{"xAxis":{"type":"category","data":["Jan","Feb","Mar"]},' +
    '"yAxis":{"type":"value"},"tooltip":{"trigger":"axis"},' +
    '"series":[{"type":"bar","data":[120,200,150]}]}';
end;
```

## Themes

The package registers the tokens and styles in [advchart.tycss](../themes/advchart.tycss) in the base layer of TyControls at startup. Built-in themes inherit these styles. Custom themes can override them. See the [chart theme keys](advancechart.md#子部件的主题键) in the Chinese API reference.

The TyControls theme builder (`tools/themebuilder`) runs independently. Use **File → Load add-on styles…** to open `themes/advchart.tycss`, or copy it into the `addons` directory beside the theme builder executable to load it at startup.

## UI language

The application, TyControls and the chart load separate translation catalogues. Add `LCLTranslator` to the `uses` clause and load the catalogues after `Application.Initialize` and before creating the form. Set `LangDir` to the directory containing the translations.

```pascal
SetDefaultLang('', LangDir);
TranslateUnitResourceStringsEx('', LangDir, 'tycontrols', 'tyControls.StrConsts');
TranslateUnitResourceStringsEx('', LangDir, 'tycontrols_advancechart',
  'tyControls.AdvanceChart.StrConsts');
```

Copy the files for your languages from [languages](../languages/). For example, rename `tycontrols.advancechart.strconsts.zh_CN.po` to `tycontrols_advancechart.zh_CN.po` and put it beside `tycontrols.zh_CN.po` and the application's translations in the same `languages` directory.

LCL treats text after the last dot as a file extension. Use `tycontrols_advancechart` without dots for the third argument. The fourth argument is the actual unit name. See [advchart_example.lpr](../examples/lazarus/advchart_example.lpr) for the complete startup code.

## TyControls versions

Until TyControls 4.0 ships, use its `main` branch. TyAdvanceChart pre-releases start with `4.0-alpha1`. The first stable release is planned alongside TyControls 4.0. Subsequent minor releases will follow their own schedule and target the latest stable TyControls. See [supported platforms and widgetsets](https://github.com/TyControls/TyControls/blob/main/README.en.md#supported-platforms).
