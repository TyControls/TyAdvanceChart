# 更新日志

本文件记录 **TyAdvanceChart** 的重要变更。正式版使用 `主版本.次版本.修订号`，预发布版另带阶段标识。

> English: [CHANGELOG.en.md](CHANGELOG.en.md).

## 未发布

- 在 Windows 上用真实鼠标点击树图节点，现在能展开和收起了，三个框架都是；其他等待「点击绘图区」的功能（例如旭日图的扇区）也一样。框架在报告松开之前会先放掉鼠标捕获，图表把这一步当成了「拖动中途鼠标被拿走」，在判断点击之前就结束了这次按下。Lazarus 上原来也有这个问题。按住时鼠标真被别的窗口拿走，拖动照旧结束。
- Delphi：和 Lazarus 一样，只有宿主设了 `TabStop := True`，图表才在左键点击时获得焦点。此前 VCL 点击从不拿焦点；FMX 任何点击都拿，`TabStop` 为 False 时也拿。
- FMX：绘制过程中要求的重绘（例如 `finished` 事件里改 Option）不再丢失；`Opacity` 对图表生效；设了 `PopupMenu` 时，图表的 `contextmenu` 事件先于菜单弹出，图表收到的按下总有对应的松开，鼠标捕获也会放掉；别的窗口拿走鼠标时拖动会结束。
- FMX：在 125%、225%、250% 屏幕缩放下，图表不再按低于屏幕的分辨率绘制后拉伸，而是按上一级整数倍绘制，再由 FMX 缩小。按精确的小数倍绘制还没有做。
- 用 `data: []` 声明、且 `min` 大于 `max` 的坐标轴重新会反转，和 4.0-alpha1 之前一样。
- Delphi 说明里写清了哪些是手动试过的、哪些只由脚本验证，新工程怎样把单元目录加进搜索路径，以及图表不会自动跟随 VCL Styles 或 FMX StyleBook。
- Lazarus 示例图库：分类标签排不下时，标签条两端有箭头，最右边有列出全部分类的下拉按钮，鼠标滚轮也能滚动。此前排不下的标签折到第二行，被标签条的高度裁掉，点不到。
- Lazarus 示例图库：示例列表、Option 编辑器和图表下方的说明之间加了分隔条，可以拖动调整大小；窗口缩放时，这几块按各自所占的比例一起变化，此前只有图表跟着变。窗口最小为 760×480。
- `lines` 系列按 visualMap 着色：颜色、透明度等通道都生效，数据项自己的 `lineStyle` 优先，`visualMap: false` 的项不参与；特效符号、两端符号和提示框的标记跟着线的颜色走。此前每条线都是系列的颜色。`large` 模式和 ECharts 一样不受影响。
- `lines` 系列的 `lineStyle.opacity` 写成不是数字的值时，图表不再抛出浮点异常，按 1 画。
- Lazarus 示例图库的中文界面补全了：此前带的图表译文只有 182 条里的 31 条，部分提示显示英文；「保存 PNG」按钮和标题栏也没有对应的译文。

## [4.0-alpha1](https://github.com/TyControls/TyAdvanceChart/releases/tag/4.0-alpha1) · 2026-12-13

这是 4.0 的首个预发布版。提供完整源码和 LCL、VCL、FMX 三套独立的 Windows x64 示例下载。

- 新增 [Delphi 预览版](delphi/README.zh-CN.md)。VCL 和 FMX 支持 Win32、Win64，提供运行期包、设计期包、多行 `Option` 编辑器和示例图库。包使用 RAD Studio 标准 BPL 目录，示例带应用图标。提供四套独立工程和多版本验证脚本，脚本已用 Delphi 10.4.2、11.3、12.3 和 13.2 分别构建并测试；在 IDE 里安装只在 Delphi 13 上手动试过。
- [示例工程](examples/README.md) 分到 `examples/lazarus` 和 `examples/delphi`。LCL、VCL 和 FMX 统一使用 `examples/assets` 下的图库与数据，动画步骤归入各自的示例。
- 图表从 TyControls 拆出来，带着它的 git 历史，成为独立项目。
- 在 FPC 最宽的实数类型是 80 位 `Extended` 的目标上（32 位 Windows、x86_64 Linux、Intel macOS），图表里不带类型的浮点常量现在是 Double，和 Win64 上一样，这些目标上的结果因此向 Win64 上的靠拢：数据全为 0 的饼图和 `roseType: 'area'` 的饼图现在和 Win64 上画得一样，占满一整圈的饼图不再多走一遍布局。32 位 Windows 上 `percentPrecision` 设得很大（约 14 以上）时饼图也不再卡死。Win64 上不变。32 位 Windows 用 FPC 实测过；x86_64 Linux 和 Intel macOS 只看了 FPC 生成的汇编，没有运行。
