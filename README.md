# TyAdvanceChart

[English](README.en.md) · [下载 4.0-alpha1](https://github.com/TyControls/TyAdvanceChart/releases/tag/4.0-alpha1) · [快速开始](#安装) · [示例图库](#示例图库) · [API 参考](docs/advancechart.md)

[![Lazarus 3.0+](docs/badges/lazarus.svg)](docs/lazarus.md) [![Delphi 10.4、11、12、13](docs/badges/delphi.svg)](delphi/README.zh-CN.md) [![修改版 LGPL](docs/badges/license.svg)](COPYING.modifiedLGPL.txt)

**TyAdvanceChart 是一款原生 Object Pascal 图表控件，支持 Lazarus LCL、Delphi VCL 和 FireMonkey（FMX）。**

把 Apache ECharts 6.1 风格的 JSON 配置赋给 `TTyAdvanceChart.Option`，即可在窗体上绘制交互式图表。图表由控件直接绘制，应用无需嵌入浏览器、WebView 或 JavaScript 运行环境。

## 三个框架的图库

| 框架 | 浅色 | 深色 |
|:---|:---:|:---:|
| Lazarus<br>**LCL** | [![Lazarus LCL 图库，浅色柱状图](docs/gallery/advchart/main-light.png)](docs/gallery/advchart/main-light.png) | [![Lazarus LCL 图库，深色柱状图](docs/gallery/advchart/main-dark.png)](docs/gallery/advchart/main-dark.png) |
| Delphi<br>**VCL** | [![Delphi VCL 图库，浅色渐变堆叠面积图](docs/gallery/vcl/main-light.png)](docs/gallery/vcl/main-light.png) | [![Delphi VCL 图库，深色渐变堆叠面积图](docs/gallery/vcl/main-dark.png)](docs/gallery/vcl/main-dark.png) |
| Delphi<br>**FMX** | [![Delphi FMX 图库，浅色速度仪表盘](docs/gallery/fmx/main-light.png)](docs/gallery/fmx/main-light.png) | [![Delphi FMX 图库，深色速度仪表盘](docs/gallery/fmx/main-dark.png)](docs/gallery/fmx/main-dark.png) |

点击截图查看原图。LCL 示例会切换整个窗口的主题。VCL 和 FMX 示例只切换图表配色，周围的控件保留各自框架的外观。

## 主要特性

- **图表与数据**　从折线、柱状、饼图和 K 线，到关系图、桑基图、地图和自定义系列。用 `dataset` 组织数据，用 `visualMap` 映射颜色和大小。
- **交互与动画**　支持提示框、图例筛选、区域缩放、刷选、时间线和多图联动。可以合并更新配置，也可以用 `dispatchAction` 触发交互。
- **主题与导出**　图表支持 TyControls 主题、浅深色切换和高 DPI 显示。可将当前图表导出为 PNG。
- **设计期编辑**　三套框架都能编辑和检查 `Option`。Lazarus 还提供自动补全、配置项参考树、系列与数据编辑器。

## 开发环境

| 框架 | 开发工具 | 目标平台 |
|---|---|---|
| Lazarus LCL | Lazarus 3.0+、FPC 3.2.2+ | [Windows、Linux、macOS](https://github.com/TyControls/TyControls#支持平台) |
| Delphi VCL | Delphi 10.4、11、12、13 | Windows 32 位和 64 位 |
| Delphi FMX | Delphi 10.4、11、12、13 | Windows 32 位和 64 位 |

**Delphi 版目前为预览版。** 脚本已用 10.4.2、11.3、12.3 和 13.2 在 Win32 和 Win64 下构建并测试；在 IDE 里安装目前只在 Delphi 13 上手动试过，Win32 与 Win64 之间有已知的浮点差异。详见[各版本工程组](delphi/README.zh-CN.md)及[与 Lazarus 的功能差异](delphi/README.zh-CN.md#与-lazarus-的差别)。

## 安装

### Lazarus LCL

1. 通过在线包管理器安装 `BGRABitmapPack`，再按 [TyControls 快速开始](https://github.com/TyControls/TyControls#快速开始)安装 `tycontrols_dt.lpk`。
2. 打开 [tyadvancechart_dt.lpk](tyadvancechart_dt.lpk)，选择 **Use → Install**。Lazarus 会一并编译运行期包，然后重启 IDE。

[在 Lazarus 中创建图表、配置主题和部署翻译](docs/lazarus.md)

### Delphi VCL 和 FMX

只想试用时，可以直接打开并运行 [GalleryVcl](examples/delphi/vcl/GalleryVcl.dproj) 或 [GalleryFMX](examples/delphi/fmx/GalleryFMX.dproj)。图库在运行时创建图表。**用窗体设计器打开 FirstChart 前，请先安装对应的设计期包。**

1. 按 Delphi 版本打开对应的工程组（[10.4](delphi/packages/10.4/TyAdvanceChart.groupproj)、[11](delphi/packages/11/TyAdvanceChart.groupproj)、[12](delphi/packages/12/TyAdvanceChart.groupproj) 或 [13](delphi/packages/13/TyAdvanceChart.groupproj)）。
2. 选择 **Release**，平台按 **IDE 的位数** 选择。右键工程组执行 **Build All Projects**。使用 32 位 IDE 时，即使应用面向 Win64，也要安装 Win32 设计期包。
3. 右键 `dclTyAdvanceChartVcl` 或 `dclTyAdvanceChartFMX`，选择 **Install**。两种框架都用就分别安装。其余六个运行期包只需编译。

工程使用 RAD Studio 的标准 BPL 目录。自己的工程还需要把编译好的单元目录加进搜索路径，安装不会自动设置，做法见 [Delphi 安装指南](delphi/README.zh-CN.md#安装到-ide)。

## 第一张图

从组件面板的 **TyControls Shapes & Charts** 页把 `TTyAdvanceChart` 拖到窗体上，将 `Name` 设为 `Chart`。在窗体的 `OnCreate` 事件中写入下面的代码。三套框架共用同一份配置。

```pascal
Chart.Option :=
  '{"xAxis":{"type":"category","data":["一月","二月","三月"]},' +
  '"yAxis":{"type":"value"},"tooltip":{"trigger":"axis"},' +
  '"series":[{"type":"bar","data":[120,200,150]}]}';
```

运行后会看到三根柱子。把 `"bar"` 改成 `"line"` 就能用同一组数据画折线图。也可以点击对象查看器中 `Option` 旁的省略号，直接编辑 JSON。

## 示例图库

三个框架共用[同一份索引](examples/assets/gallery/index.json)。25 个分类共 273 个条目，其中 270 个带有可加载的配置，另 3 个注明了未收录原因。图库支持编辑配置、查看诊断、播放多步示例和导出 PNG。

| 框架 | 完整图库 | 入门示例 |
|---|---|---|
| Lazarus LCL | [LCL 图库](examples/lazarus/advchart_example.lpi) | [Pascal 示例](docs/lazarus.md#用代码创建图表) |
| Delphi VCL | [Gallery](examples/delphi/vcl/GalleryVcl.dproj) | [FirstChart](examples/delphi/vcl/FirstChartVcl.dproj) |
| Delphi FMX | [Gallery](examples/delphi/fmx/GalleryFMX.dproj) | [FirstChart](examples/delphi/fmx/FirstChartFMX.dproj) |

下面是 FMX 图库导出的九个示例。点击图表名称查看对应的 JSON 配置。

| [堆叠面积图](examples/assets/gallery/area-stack-gradient.json)<br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/gallery/charts/area-stack-gradient-dark.png"><img src="docs/gallery/charts/area-stack-gradient-light.png" alt="堆叠面积图" width="270"></picture> | [圆角柱状图](examples/assets/gallery/bar-stack-borderRadius.json)<br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/gallery/charts/bar-stack-borderRadius-dark.png"><img src="docs/gallery/charts/bar-stack-borderRadius-light.png" alt="圆角柱状图" width="270"></picture> | [环形图](examples/assets/gallery/pie-borderRadius.json)<br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/gallery/charts/pie-borderRadius-dark.png"><img src="docs/gallery/charts/pie-borderRadius-light.png" alt="环形图" width="270"></picture> |
|:---:|:---:|:---:|
| [K 线图](examples/assets/gallery/candlestick-sh-2015.json)<br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/gallery/charts/candlestick-sh-2015-dark.png"><img src="docs/gallery/charts/candlestick-sh-2015-light.png" alt="K 线图" width="270"></picture> | [雷达图](examples/assets/gallery/radar.json)<br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/gallery/charts/radar-dark.png"><img src="docs/gallery/charts/radar-light.png" alt="雷达图" width="270"></picture> | [仪表盘](examples/assets/gallery/gauge-stage.json)<br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/gallery/charts/gauge-stage-dark.png"><img src="docs/gallery/charts/gauge-stage-light.png" alt="仪表盘" width="270"></picture> |
| [关系图](examples/assets/gallery/graph.json)<br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/gallery/charts/graph-dark.png"><img src="docs/gallery/charts/graph-light.png" alt="关系图" width="270"></picture> | [桑基图](examples/assets/gallery/sankey-simple.json)<br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/gallery/charts/sankey-simple-dark.png"><img src="docs/gallery/charts/sankey-simple-light.png" alt="桑基图" width="270"></picture> | [热力图](examples/assets/gallery/heatmap-cartesian.json)<br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/gallery/charts/heatmap-cartesian-dark.png"><img src="docs/gallery/charts/heatmap-cartesian-light.png" alt="热力图" width="270"></picture> |

如需移动程序或补充 `china`、`world`、`HK` 等地图，请参阅[示例运行说明](examples/README.md)和[共享资源说明](examples/README.md#共享内容)。

## ECharts 兼容性

项目以 Apache ECharts 6.1 为参考。[对照测试](tools/advchart-oracle/)在 Node.js 中运行 ECharts，再把同一份配置在两端产生的布局、颜色、事件和动画数值逐项比较。使用控件的应用无需安装 Node.js。

`Option` 接收 JSON 文本。带 JavaScript 函数的示例需要把回调改写成 [Pascal 方法](docs/advancechart.md#6-函数型选项)，再通过 `@名称` 引用。有关文本度量、动画和其他行为的差异，见[与 ECharts 的差异](docs/advancechart.md#12-与-echarts-的差异)。

## 文档与参与

- [API 参考](docs/advancechart.md)涵盖属性、事件、地图、图片、键盘操作与设计期功能，平台相关说明以 LCL 为主。
- [Lazarus 指南](docs/lazarus.md)和 [Delphi 指南](delphi/README.zh-CN.md)分别介绍安装、主题和各框架的使用细节。
- [提交问题或建议](https://github.com/TyControls/TyAdvanceChart/issues) · [贡献指南](CONTRIBUTING.md) · [更新日志](CHANGELOG.md)

## 与 TyControls 的关系

TyAdvanceChart 从 [TyControls](https://github.com/TyControls/TyControls) 拆分出来，三个框架共用图表核心。LCL 版依赖 TyControls 和 BGRABitmap。Delphi 工程已包含所需的 [TyControls 核心源码](delphi/core/README.md)，无需另装 Lazarus 的控件包。

## 许可与致谢

TyAdvanceChart 采用[修改版 LGPL](COPYING.modifiedLGPL.txt)，详见 [LGPL 正文](COPYING.LGPL.txt)及链接例外条款。感谢 Apache ECharts 和 ZRender 项目。移植代码、示例、地图和其他第三方材料的来源与许可见[第三方声明](THIRD-PARTY-NOTICES.md)。
