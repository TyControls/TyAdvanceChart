# 示例程序

| 框架 | 完整图库 | 最小示例 |
| --- | --- | --- |
| Lazarus LCL | [advchart_example.lpi](lazarus/advchart_example.lpi) | [安装及代码示例](../docs/lazarus.md) |
| Delphi VCL | [GalleryVcl.dproj](delphi/vcl/GalleryVcl.dproj) | [FirstChartVcl.dproj](delphi/vcl/FirstChartVcl.dproj) |
| Delphi FMX | [GalleryFMX.dproj](delphi/fmx/GalleryFMX.dproj) | [FirstChartFMX.dproj](delphi/fmx/FirstChartFMX.dproj) |

## 运行

在 Delphi 窗体设计器中打开 FirstChart 前，先[安装对应的 VCL 或 FMX 设计期包](../delphi/README.zh-CN.md#安装到-ide)。Gallery 在运行时创建图表，可以直接打开。

在仓库根目录构建。Lazarus 需先安装 TyControls、BGRABitmap 和图表包。Delphi 共用上表中的四个工程，已用 10.4.2、11.3、12.3 和 13.2 分别构建并测试 Win32、Win64 版本。使用对应版本的 RAD Studio 命令提示符运行 MSBuild，工程已经包含源码搜索路径，命令行编译无需安装设计期包。将 `Win64` 换成 `Win32` 可生成 32 位程序。

```bat
lazbuild examples\lazarus\advchart_example.lpi
msbuild examples\delphi\vcl\GalleryVcl.dproj /t:Build /p:Platform=Win64 /p:Config=Release
msbuild examples\delphi\fmx\GalleryFMX.dproj /t:Build /p:Platform=Win64 /p:Config=Release
```

Lazarus 的程序在 `examples/lazarus/lib/<cpu>-<os>/`，Delphi 的程序在 `delphi/lib/<版本>/examples/<平台>/Release/`。单独分发图库时，把 [assets](assets/) 整个目录放在程序旁边。Lazarus 的翻译还需要 [languages](lazarus/languages/) 目录。Delphi 也可把 assets 或其中的 gallery 目录作为第一个命令行参数。

## 试用图库

1. 选一个分类和示例。Delphi 用下拉框选分类，Lazarus 用分类标签。标签排不下时，用标签条两端的箭头或鼠标滚轮滚动，也可以点最右边的下拉按钮，从全部分类里选。Delphi 右上角可以切换示例标题和按钮的显示语言。
2. 在中间编辑 Option，点击 **Apply** 重画。图表下方显示解析错误、未识别的选项或资源缺失原因。Delphi 还可以用 **Format JSON** 整理缩进。Lazarus 的示例列表、编辑器和图表下方的说明之间有分隔条，可以拖动调整大小；窗口缩放时，这几块按各自所占的比例一起变化。
3. 用 **Save PNG** 导出当前图表。更换内置主题和明暗模式，可检查图表在不同主题下的效果。
4. 选择 `bar-race` 或 `pie-parliament-transition` 查看多步播放。**Next** 手动前进一步。应用修改会停止自动播放。大型示例可能只显示配置开头，保留原文不编辑时会使用完整配置。

可以直接用示例 ID 启动图库，或用 `--shot` 保存单张图后退出。下面的命令使用 Delphi 13 的 Win64 输出目录。

```bat
delphi\lib\13\examples\Win64\Release\GalleryVcl.exe --example bar-race
delphi\lib\13\examples\Win64\Release\GalleryFMX.exe --shot pie.png default dark --example pie-simple
```

## 共享内容

- Lazarus、VCL 和 FMX 的程序共用 [Ty 应用图标](lazarus/advchart_example.ico)。Delphi 工程在编译时引用它，发布程序时不需要单独分发图标。
- [gallery/index.json](assets/gallery/index.json) 是三个程序的目录。当前 25 个分类共 273 项，270 项带配置，另外 3 项说明了缺失原因。18 个多步示例按顺序读取帧文件，列表只显示所属示例。
- [handlers](assets/handlers/) 保存索引读取、回调、自定义系列、投影和数据生成的 Pascal 代码。FPC 和 Delphi 直接编译同一份源码。[data](assets/data/)、[images](assets/images/) 和 [maps](assets/maps/) 存放配套资源。图库附带美国、瑞士、冰岛的地图和三张 SVG。使用 `china`、`world` 或 `HK` 的示例会提示缺少地图。将 `<名称>.json` 或 `<名称>.geo.json` 放入 [assets/maps](assets/maps/) 后重新运行即可。
- [delphi/shared](delphi/shared/) 保存 VCL 和 FMX 共用的图库窗口、编辑和播放逻辑。两个 FirstChart 各自使用原生 DFM 或 FMX 窗体，独立于图库。

## 回归测试

下面的命令在 Win32、Win64 上编译测试，读取实际窗体，检查编辑、主题、动画、PNG 和共享数据，并逐个渲染所有已转换条目。去掉 `--all-examples` 可以跳过全量渲染。将 `--pcp` 指向已编译依赖包的 Lazarus 私有配置后，测试还会比较十张图在亮暗两种模式下的像素和主题值。

```bat
python -B scripts\delphi-matrix.py --all-examples --jobs 4
```

[Delphi 安装与差异](../delphi/README.zh-CN.md) · [Delphi guide](../delphi/README.md) · [第三方声明](../THIRD-PARTY-NOTICES.md)
