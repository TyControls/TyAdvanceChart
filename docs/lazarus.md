# 在 Lazarus 中使用 TTyAdvanceChart

[项目首页](../README.md) · [English](lazarus.en.md) · [Delphi 安装说明](../delphi/README.zh-CN.md)

## 安装

1. 准备 Lazarus 3.0 或更高版本和 FPC 3.2.2 或更高版本。从在线包管理器（OPM）安装 `BGRABitmapPack`。
2. 按 [TyControls 的快速开始](https://github.com/TyControls/TyControls#快速开始)安装 `tycontrols_dt.lpk`。允许 Lazarus 重新编译并重启。
3. 在 Lazarus 中打开本仓库的 [tyadvancechart_dt.lpk](../tyadvancechart_dt.lpk)，选择 **Use → Install**。IDE 会一并编译运行期包 [tyadvancechart.lpk](../tyadvancechart.lpk)。
4. 重启后，从 **TyControls Shapes & Charts** 页把 `TTyAdvanceChart` 拖到窗体上。点对象查看器中 `Option` 旁的省略号，输入图表配置。

要查看完整示例，打开 [advchart_example.lpi](../examples/lazarus/advchart_example.lpi) 并运行。也可以在仓库根目录执行 `lazbuild examples/lazarus/advchart_example.lpi`。移动程序时请一并带上[共享资源](../examples/README.md#运行)。

## 用代码创建图表

在窗体单元的 `uses` 中加入 `Controls` 和 `tyControls.AdvanceChart`。下面的代码适用于普通 `TForm`。如果使用 `TTyForm`，把 `Chart.Parent` 设为 `Surface`。

```pascal
procedure TForm1.FormCreate(Sender: TObject);
var
  Chart: TTyAdvanceChart;
begin
  Chart := TTyAdvanceChart.Create(Self);
  Chart.Parent := Self;
  Chart.Align := alClient;
  Chart.Option :=
    '{"xAxis":{"type":"category","data":["一月","二月","三月"]},' +
    '"yAxis":{"type":"value"},"tooltip":{"trigger":"axis"},' +
    '"series":[{"type":"bar","data":[120,200,150]}]}';
end;
```

## 主题

[advchart.tycss](../themes/advchart.tycss) 定义了图表的主题令牌和样式。包在启动时将它们注册到 TyControls 的基础主题层。内置主题会继承这些样式，自定义主题可以覆盖它们。详见[图表主题键](advancechart.md#子部件的主题键)。

TyControls 的主题编辑器 `tools/themebuilder` 是独立程序。可以在 **文件 → 载入附加包样式…** 中选择 `themes/advchart.tycss`，也可以把该文件复制到主题编辑器旁的 `addons` 目录，供下次启动时自动加载。

## 界面语言

LCL、TyControls 和图表各自加载翻译。引入 `LCLTranslator`，在 `Application.Initialize` 之后、创建窗体之前按以下顺序加载。`LangDir` 指向程序的翻译目录。

```pascal
SetDefaultLang('', LangDir);
TranslateUnitResourceStringsEx('', LangDir, 'tycontrols', 'tyControls.StrConsts');
TranslateUnitResourceStringsEx('', LangDir, 'tycontrols_advancechart',
  'tyControls.AdvanceChart.StrConsts');
```

部署时，从 [languages](../languages/) 复制所需语言的文件。例如把 `tycontrols.advancechart.strconsts.zh_CN.po` 重命名为 `tycontrols_advancechart.zh_CN.po`，与 `tycontrols.zh_CN.po` 及应用自己的翻译文件放在同一个 `languages` 目录。

LCL 会把最后一个点号后面的部分视为扩展名，因此第三个参数使用不含点号的 `tycontrols_advancechart`。第四个参数保留真实单元名。完整代码见 [advchart_example.lpr](../examples/lazarus/advchart_example.lpr)。

## 与 TyControls 的版本关系

TyControls 4.0 发布前，Lazarus 用户请使用 TyControls 的 `main` 分支。TyAdvanceChart 从 `4.0-alpha1` 起提供预发布版。首个正式版计划与 TyControls 4.0 同时发布，之后独立安排次版本，并保持与 TyControls 最新稳定版兼容。可用平台与窗口组件集见 [TyControls 支持平台](https://github.com/TyControls/TyControls#支持平台)。
