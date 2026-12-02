# 巴菲特投资研究 Skill

在 Codex 和 Claude Code 中用巴菲特公开记录中的方法研究企业、估值和投资组合。Skill 会按任务查阅一手资料，区分事实与假设，并给出反方证据和需要复核的条件。当前版本为 **1.0.0**，资料核验基准日为 **2026-12-01**。

## 安装

在 GitHub 仓库首页选择 **Code → Download ZIP**，完整解压后进入解压目录。也可以使用刚克隆的完整仓库。

| 系统 | 安装方式 |
| --- | --- |
| macOS | 双击 `Install-Mac.command`，或运行 `bash install.sh` |
| Linux | 运行 `bash install.sh` |
| Windows | 双击 `Install-Windows.cmd`，或运行 `powershell.exe -NoProfile -File .\install.ps1` |

安装器默认将 Skill 安装到 Codex 和 Claude Code 的个人技能目录。单工具安装、项目级安装和升级说明见 [安装指南](INSTALL.md)。安装过程会校验发布包，使用内附计算器需要 Python 3.9 或更新版本。

## 调用示例

Codex 使用 `$warren-buffett`，Claude Code 使用 `/warren-buffett`。

```text
$warren-buffett 分析这家企业：[公司名、交易所、证券类别]。
先查最新一手资料，再判断护城河、正常化股东收益、安全边际和最强反方。
列出会改变结论的证据，以及最值得跟踪的指标。
```

仓库包含 [Skill 入口](warren-buffett/SKILL.md)、20 个历史案例、研究模板、估值与组合压力测试脚本。测试覆盖和系统验证范围见 [验证记录](VALIDATION.md)。
