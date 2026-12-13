# 在 Delphi 里使用 TTyAdvanceChart

这个预览版在 Delphi 13 上验证，VCL 和 FMX 都支持 Win32、Win64。旧版 Delphi 和 C++Builder 尚未验证。FMX 的 macOS Intel 和 Apple Silicon 目标只检查单元编译，尚未在 Mac 上链接或运行。Lazarus 继续使用原来的 TyControls 和 BGRABitmap 安装方式。

## 先运行示例

| 框架 | 一个窗体、一张图 | 图库 |
|---|---|---|
| VCL | [FirstChartVcl.dproj](../examples/delphi/vcl/FirstChartVcl.dproj) | [GalleryVcl.dproj](../examples/delphi/vcl/GalleryVcl.dproj) |
| FMX | [FirstChartFMX.dproj](../examples/delphi/fmx/FirstChartFMX.dproj) | [GalleryFMX.dproj](../examples/delphi/fmx/GalleryFMX.dproj) |

示例带有源码搜索路径，可以直接编译。图库按[索引](../examples/assets/gallery/index.json)展示 25 类示例。可切换中英文标题、内置主题和明暗模式，编辑或格式化 Option，查看诊断，播放多步示例并保存 PNG。移动程序时，把 [assets](../examples/assets) 目录放到程序旁，或把目录作为第一个参数传入。详见[示例说明](../examples/README.md)。

入门示例把图表和 `Option` 保存在 [DFM](../examples/delphi/vcl/ChartWindow.dfm) 或 [FMX](../examples/delphi/fmx/ChartWindow.fmx) 窗体里。未安装设计期包时，建议使用下面的命令行构建方式。若 IDE 提示找不到控件类，请取消打开窗体，安装设计期包后再打开，避免保存时丢失控件。

在仓库根目录打开 RAD Studio 命令提示符，按需将 `Win64` 换成 `Win32`。

```bat
msbuild examples\delphi\vcl\FirstChartVcl.dproj /t:Build /p:Platform=Win64 /p:Config=Release
msbuild examples\delphi\fmx\GalleryFMX.dproj /t:Build /p:Platform=Win64 /p:Config=Release
```

示例输出到 `delphi\lib\examples\Win64\Release`。默认把控件编入程序，无需另带图表运行库或第三方 DLL。

## 安装到 IDE

1. 打开 [TyAdvanceChart.groupproj](packages/TyAdvanceChart.groupproj)，选择 Release，为所需平台执行 Build All。也可在上面的命令提示符执行以下命令。
   ```bat
   msbuild delphi\packages\TyAdvanceChart.groupproj /t:Build /p:Platform=Win32 /p:Config=Release
   msbuild delphi\packages\TyAdvanceChart.groupproj /t:Build /p:Platform=Win64 /p:Config=Release
   ```
2. 每个平台在 `delphi\lib\Win32\Release` 或 `delphi\lib\Win64\Release` 生成 6 个运行期包、2 个设计期包及对应的 DCU 和 DCP。选择与 **IDE 本身位数**相同的输出目录。启动 IDE 时让这个目录在进程的 `PATH` 里，使它能找到依赖的运行期包。同一个进程只放一套位数的目录。
3. 在 IDE 的 Component → Install Packages → Add 中选择 `dclTyAdvanceChartVcl.bpl` 和 `dclTyAdvanceChartFMX.bpl`，可按需只装一个。为每个**应用目标平台**把对应的 Release 目录加入项目的 Delphi Compiler → Search path，或该平台的 Library path。
4. 在 VCL 或 FMX 窗体上，从 **TyControls Shapes & Charts** 放入 `TTyAdvanceChart`。点 `Option` 属性的省略号或右键选 **Edit chart Option...**，可以编辑多行 JSON、格式化、检查问题，双击诊断可定位。保存、关闭再打开窗体，检查内容是否保留。

也可以按示例工程的搜索路径从源码编译。VCL 引用 `Vcl.tyControls.AdvanceChart`，FMX 引用 `FMX.tyControls.AdvanceChart`。不要直接把 Lazarus 的同名单元或 `source/lazarus` 放进 Delphi 工程。

## 配置、主题和导出

给窗体上的 `Chart` 设置 Delphi 字符串即可。解析问题可从 `Chart.OptionError` 读取。

```pascal
Chart.Option := '{"xAxis":{"type":"category","data":["A","B","C"]},'
  + '"yAxis":{},"series":[{"type":"bar","data":[2,8,5]}]}';
Chart.SaveToFile('chart.png');
```

图表使用 TyControls 主题。VCL Styles 和 FMX StyleBook 的变化不会自动切换图表主题。在应用切换主题时同步调用下面的代码。引入 `tyControls.BuiltinThemes`，再按框架引入 `Vcl.tyControls.Controller` 或 `FMX.tyControls.Controller`。

```pascal
TyRegisterBuiltinThemes;
TyDefaultController.ThemeName := 'default';
TyDefaultController.Mode := 'dark';  // 'light' 切回亮色
```

`RenderToBitmap` 和 `RenderConnectedToBitmap` 返回 `tyControls.Bitmap.TTyBitmap`，由调用方释放。各框架的 `Vcl.tyControls.Canvas` 或 `FMX.tyControls.Canvas` 提供 `TyToBitmap(Source, Dest)` 和 `TyFromBitmap(Source, Dest)`，目标对象由调用方创建。原生位图预乘透明度后，半透明像素的 RGB 往返转换可能有舍入误差。

`OptionComponent`、`CustomVisualMetaJson`、`ConvertToPixelData`、`ConvertFromPixelData`、`ConvertToLayoutData` 和 `ContainPixelData` 使用 `fpjson` 的类型。若还引用了 `System.JSON`，请明确写出 `fpjson.TJSONData` 或 `fpjson.TJSONArray`。例如，把 `CustomVisualMetaJson` 的返回值赋给 `System.JSON.TJSONArray` 会报 `E2010 Incompatible types: 'System.JSON.TJSONArray' and 'fpjson.TJSONArray'`。

## 与 Lazarus 的差别

| 功能 | Delphi 预览版 |
|---|---|
| 工具箱「另存为图片」 | 先触发 `OnToolboxSaveAsImage`，没人接管时打开框架的保存对话框。 |
| 工具箱「数据视图」 | 单页多行文本框，标题、刷新、关闭和只读设置来自 `Option`。应用提供的表格显示为只读、以制表符分隔的文本，也可传入自定义控件。 |
| 导出 WebP | 实际输出 PNG，返回对应的类型和 MIME。 |
| `image://列表/序号` | 暂不支持图像列表，走图片解析失败的处理流程。没有 `TyChartRegisterImageList`。 |
| 无障碍 | 保留键盘导航，屏幕阅读器暂时无法读取图表内容。 |
| 界面语言 | 内置界面为英文，不加载 Lazarus 的中文翻译文件。 |
| 设计期 | 支持多行编辑、格式化和检查，暂不提供自动补全、选项树和系列对话框。 |

## 发布前检查

VCL 图表默认在控件内启用双缓冲，整帧画好后再显示，窗体无需额外设置。[悬停测试](tests/framework/tyadvchart_vcl_hover.dpr) 在屏幕外发送鼠标移动消息，检查普通重绘和局部重绘时的提示框与背景是否一起显示。

在 32 位和 64 位 IDE 分别检查两个设计期包共存、拖放、中文多行 `Option` 保存重开和编译运行。在 100%、150%、200% 缩放的实际屏幕上跨屏拖动窗体，核对文字清晰度、鼠标命中、滚轮缩放及提示框位置。自动测试覆盖了窗体流、输入事件和三种缩放下的离屏重绘。实机跨屏和设计器检查仍待完成。

[构建和测试命令](README.md#checking-the-controls) · [第三方声明](../THIRD-PARTY-NOTICES.md)
