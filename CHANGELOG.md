# 更新日志

本文件记录 **TyAdvanceChart** 的重要变更。正式版使用 `主版本.次版本.修订号`，预发布版另带阶段标识。

> English: [CHANGELOG.en.md](CHANGELOG.en.md).

## [4.0-alpha1](https://github.com/TyControls/TyAdvanceChart/releases/tag/4.0-alpha1) · 2026-12-13

这是 4.0 的首个预发布版。提供完整源码和 LCL、VCL、FMX 三套独立的 Windows x64 示例下载。

- 修复 Delphi IDE 打开工程组时项目列表为空的问题。运行期包和设计期包改用 RAD Studio 标准 BPL 目录，方便设计器加载依赖。
- 修复 VCL 图表在鼠标移动时闪烁的问题，为 Delphi 示例加入应用图标。
- 新增 [Delphi 预览版](delphi/README.zh-CN.md)。提供四套独立工程和多版本验证脚本，已用 Delphi 10.4.2、11.3、12.3 和 13.2 分别构建并测试。VCL 和 FMX 支持 Win32、Win64，提供运行期包、设计期包、多行 `Option` 编辑器和示例图库。
- [示例工程](examples/README.md) 分到 `examples/lazarus` 和 `examples/delphi`。LCL、VCL 和 FMX 统一使用 `examples/assets` 下的图库与数据，动画步骤归入各自的示例。
- 图表从 TyControls 拆出来，带着它的 git 历史，成为独立项目。
- 在 FPC 最宽的实数类型是 80 位 `Extended` 的目标上（32 位 Windows、x86_64 Linux、Intel macOS），图表里不带类型的浮点常量现在是 Double，和 Win64 上一样，这些目标上的结果因此向 Win64 上的靠拢：数据全为 0 的饼图和 `roseType: 'area'` 的饼图现在和 Win64 上画得一样，占满一整圈的饼图不再多走一遍布局。32 位 Windows 上 `percentPrecision` 设得很大（约 14 以上）时饼图也不再卡死。Win64 上不变。32 位 Windows 用 FPC 实测过；x86_64 Linux 和 Intel macOS 只看了 FPC 生成的汇编，没有运行。
