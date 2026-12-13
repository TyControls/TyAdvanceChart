# 在 Delphi 里使用 TTyAdvanceChart

VCL 和 FMX 以 Delphi 10.4 为最低目标，四代工程都提供 Win32 和 Win64 运行期包，共用同一套控件源码和示例。点击版本号打开工程组。下表记录的是[验证脚本](#验证本机已安装的版本)在命令行下构建并运行的结果。

| Delphi | 实测版本 | 设计期包 | Windows 自动测试 |
|---|---|---|---|
| [10.4 Sydney](packages/10.4/TyAdvanceChart.groupproj) | 10.4.2 | Win32 | 包、控件和示例通过 |
| [11 Alexandria](packages/11/TyAdvanceChart.groupproj) | 11.3 | Win32 | 包、控件和示例通过 |
| [12 Athens](packages/12/TyAdvanceChart.groupproj) | 12.3 | Win32、可选 Win64 | 包、控件和示例通过 |
| [13 Florence](packages/13/TyAdvanceChart.groupproj) | 13.2 | Win32、可选 Win64 | 包、控件和示例通过 |

这张表有两点没有覆盖：

- **在 IDE 里安装，目前只在 Delphi 13 的 32 位 IDE 里手动走过一遍。** 10.4、11、12 的工程组，以及 12、13 的 64 位 IDE，只由脚本构建和加载过，还没有在各自的 IDE 里打开。在这些环境里遇到问题请反馈。
- **与 Lazarus 结果逐项对齐的是 Win64。** Win32 能构建、能运行同样的示例，32 位 IDE 加载的也是它，但共享测试里有 32 项在 Win32 上结果不同（[x87 浮点差异](#验证本机已安装的版本)）。

设计期包的位数跟随 **IDE 进程**。用 32 位 IDE 开发 64 位应用时，安装 Win32 设计期包，应用链接 Win64 运行期包。12 和 13 在已安装 Win64 `designide.dcp` 时额外构建 Win64 设计期包。

Delphi 13 的 FMX 还检查了 macOS Intel 和 Apple Silicon 单元编译。Mac 上的链接和运行、C++Builder 均未验证。Lazarus 继续使用原来的 TyControls 和 BGRABitmap 安装方式。

## 先运行示例

| 框架 | 一个窗体、一张图 | 图库 |
|---|---|---|
| VCL | [FirstChartVcl.dproj](../examples/delphi/vcl/FirstChartVcl.dproj) | [GalleryVcl.dproj](../examples/delphi/vcl/GalleryVcl.dproj) |
| FMX | [FirstChartFMX.dproj](../examples/delphi/fmx/FirstChartFMX.dproj) | [GalleryFMX.dproj](../examples/delphi/fmx/GalleryFMX.dproj) |

示例带有源码搜索路径，可以直接编译。图库按[索引](../examples/assets/gallery/index.json)展示 25 类示例。可切换中英文标题、内置主题和明暗模式，编辑或格式化 Option，查看诊断，播放多步示例并保存 PNG。移动程序时，把 [assets](../examples/assets) 目录放到程序旁，或把目录作为第一个参数传入。详见[示例说明](../examples/README.md)。

入门示例把图表和 `Option` 保存在 [DFM](../examples/delphi/vcl/ChartWindow.dfm) 或 [FMX](../examples/delphi/fmx/ChartWindow.fmx) 窗体里。在窗体设计器里打开前，请先[安装对应的设计期包](#安装到-ide)。只想运行示例时，可以直接用下面的命令构建。若 IDE 提示找不到控件类，请取消打开窗体，安装设计期包后再打开，避免保存时丢失控件。

在仓库根目录打开 RAD Studio 命令提示符，按需将 `Win64` 换成 `Win32`。

```bat
msbuild examples\delphi\vcl\FirstChartVcl.dproj /t:Build /p:Platform=Win64 /p:Config=Release
msbuild examples\delphi\fmx\GalleryFMX.dproj /t:Build /p:Platform=Win64 /p:Config=Release
```

示例按编译器版本分别输出，例如 Delphi 13 的 Win64 程序在 `delphi\lib\13\examples\Win64\Release`。默认把控件编入程序，无需另带图表运行库或第三方 DLL。

## 安装到 IDE

1. 正常启动 Delphi，从上表打开对应版本的 `TyAdvanceChart.groupproj`。选择 **Release**，平台按 **IDE 的位数** 选择。32 位 IDE 选 **Win32**，即使最终应用要编译成 Win64。
2. 在工程管理器中右键工程组，选择 **Build All Projects**。支持设计器的平台会生成 6 个运行期包和 2 个设计期包。
3. 右键 `dclTyAdvanceChartVcl` 或 `dclTyAdvanceChartFMX`，选择 **Install**。两种框架都用就分别安装。其余 6 个包只需编译。
4. 打开对应的 FirstChart 窗体，或从 **TyControls Shapes & Charts** 拖一个 `TTyAdvanceChart` 到新窗体。点 `Option` 旁的省略号或右键选 **Edit chart Option...** 即可编辑和检查 JSON。
5. **编译自己的工程前，还要告诉编译器单元在哪。** 安装设计期包不会自动完成这一步，新工程否则会停在 `F2613 Unit 'Vcl.tyControls.AdvanceChart' not found`。把下表右栏的 DCU 目录（例如 `<仓库>\delphi\lib\13\Win32\Release`）加到 **Tools → Options → Language → Delphi → Library → Library path**，每个要编译的平台各加一次；也可以只加到工程自己的搜索路径。详见下面的「编译自己的应用」。

**包文件的位置**

工程使用 [RAD Studio 标准包目录](https://docwiki.embarcadero.com/RADStudio/Florence/en/Package_Dynamic_Library_File)。默认安装下无需修改 `PATH`。也可通过 **Component → Install Packages → Add** 从下表对应目录选择 `dclTyAdvanceChartVcl.bpl` 或 `dclTyAdvanceChartFMX.bpl`。

| 平台 | 运行期和设计期 BPL | DCU、DCP 和编译资源 |
| --- | --- | --- |
| Win32 | `$(BDSCOMMONDIR)\Bpl` | `delphi\lib\<版本>\Win32\Release` |
| Win64 | `$(BDSCOMMONDIR)\Bpl\Win64` | `delphi\lib\<版本>\Win64\Release` |

例如 Delphi 13 的 Win32 目录通常是 `C:\Users\Public\Documents\Embarcadero\Studio\37.0\Bpl`。同一平台的 Debug 和 Release 使用相同的 BPL 文件名，安装时请使用 Release。

升级时，若已注册过 `delphi\lib` 下的设计期包，先在 **Component → Install Packages** 中移除对应旧条目。重新打开工程组，完整构建后安装新包。若上次安装失败且没有对应条目，可跳过移除步骤。

**编译自己的应用**

示例自带搜索路径。新工程若使用预编译单元，为每个应用目标平台构建对应的 Release 包，将上表右栏目录的绝对路径加入项目的 **Delphi Compiler → Search path** 或该平台的 **Library path**。也可在仓库根目录用对应版本的 RAD Studio 命令提示符构建包。下面以 Delphi 13 为例，其他版本把目录 `13` 换成 `10.4`、`11` 或 `12`。

```bat
msbuild delphi\packages\13\TyAdvanceChart.groupproj /t:Build /p:Platform=Win32 /p:Config=Release
msbuild delphi\packages\13\TyAdvanceChart.groupproj /t:Build /p:Platform=Win64 /p:Config=Release
```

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
| 键盘焦点 | 和 Lazarus 一样，宿主把 `TabStop` 设为 `True` 之前图表不拿焦点。设了之后，左键点击或 Tab 让它获得焦点，方向键在数据项之间移动。FMX 上的开关同样是 `TabStop`，只设 `CanFocus` 不会让图表拿到焦点。 |
| 无障碍 | 保留键盘导航，屏幕阅读器暂时无法读取图表内容。 |
| FMX 的屏幕缩放 | 图表只按整数倍绘制。在 125%、175%、225%、250% 下，它按上一级整数倍绘制，再由 FMX 缩小显示，文字比 100% 或 200% 时略软，也比同样设置下的 VCL 略软。 |
| FMX 的右键 | 设了 `PopupMenu` 时，图表的 `contextmenu` 事件先于菜单弹出。Delphi 12、13 在 Windows 上，图表还会先收到这次松开。FMX 在按下时就弹菜单的环境（Delphi 10.4、11 的 Windows，以及 macOS）里，图表收不到这次按下和松开，而且设了 `TabStop` 的图表右键也会拿到焦点。测试把两种次序都重放了一遍；没有在 Mac 上运行过。 |
| 界面语言 | 内置界面为英文，不加载 Lazarus 的中文翻译文件。 |
| 设计期 | 支持多行编辑、格式化和检查，暂不提供自动补全、选项树和系列对话框。 |

## 验证本机已安装的版本

在仓库根目录运行以下命令。日常使用工程组和示例无需安装 Python。

```bat
python -B scripts\delphi-matrix.py --list
python -B scripts\delphi-matrix.py --all-examples --jobs 4
```

脚本从 RAD Studio 环境、注册表和默认安装目录查找编译器，依次构建每版的包和四个示例，再运行 VCL、FMX 控件测试。`--all-examples` 还会逐项渲染图库。`--jobs` 只控制同一版本的控件测试并行数。`MISSING` 表示未找到该版本，加 `--require-all` 可在缺少任一版本时返回失败。只测当前 RAD Studio 命令提示符对应的版本可用 `--bin "%BDS%\bin"`。自动测试将 BPL 定向到 `delphi\lib\<版本>\Bpl` 及其 Win64 子目录，不覆盖公共目录里的包，也不向 IDE 注册组件。

同一个示例工程的 `.res` 等临时文件由 MSBuild 写入工程目录。多版本验证请在一次脚本调用中完成，避免用多个进程同时构建同一示例。编译器装在自定义目录时，脚本会将该版本、该平台的 `lib\Win32\release` 或 `lib\Win64\release` 加入命令行单元搜索路径，无需改动全局 `dcc*.cfg`。

另可用下面的命令对比共享测试的[预期结果](tests/expected/)。四个版本的结果一致。每轮 925 项中有 14 项仅适用于 FPC，Win64 其余项目全部通过，Win32 有 32 项已记录的 x87 浮点差异。部分差异可能影响临界值附近的标签显示。

```bat
python -B scripts\delphi-probe.py --bin "%BDS%\bin" --tests
```

## 发布前检查

VCL 图表默认在控件内启用双缓冲，整帧画好后再显示，窗体无需额外设置。[悬停测试](tests/framework/tyadvchart_vcl_hover.dpr) 在屏幕外发送鼠标移动消息，检查普通重绘和局部重绘时的提示框与背景是否一起显示。

[输入测试](tests/framework/tyadvchart_input_vcl.dpr)（[FMX 版](tests/framework/tyadvchart_input_fmx.dpr)）在同样的屏幕外窗口上按鼠标键，VCL 发真实的按键消息，FMX 经窗体送入。检查：点击时谁拿焦点；正常松开算一次点击，按住时鼠标被别的窗口拿走则不算；FMX 上还检查带弹出菜单的右键（FMX 弹菜单的两种次序都测）、绘制过程中要求的重绘、`Opacity`，以及 100% 到 250% 各级缩放下缓存的倍数。

在各版本实际提供的 IDE 位数下检查两个设计期包共存、拖放、中文多行 `Option` 保存重开和编译运行。在 100%、125%、150%、200% 缩放的实际屏幕上跨屏拖动窗体，核对文字清晰度、鼠标命中、滚轮缩放及提示框位置。自动测试覆盖了窗体流、输入事件和各级缩放下的离屏重绘。实机跨屏和设计器检查仍待完成，目前手动做过的只有 Delphi 13 的 32 位 IDE 安装。

[构建和测试命令](README.md#checking-the-controls) · [第三方声明](../THIRD-PARTY-NOTICES.md)
