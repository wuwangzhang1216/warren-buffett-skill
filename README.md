**[简体中文](README.md)** · [English](README.en.md)

![巴菲特投资研究封面，米白纸面上的深绿标题与摊开的账本](docs/images/banner.jpg)

# 用企业所有者的视角做投资研究

**巴菲特投资研究**是一个适用于 **Codex** 和 **Claude Code** 的开源 Skill。它把巴菲特在股东信和公开记录中展示的方法变成可复核的研究流程。读财报时，追问企业靠什么赚钱、能为股东创造多少现金收益。做判断时，写清什么价格留有安全边际、什么证据会推翻结论。

[快速安装](#快速安装) · [试一次公司研究](#第一次使用) · [翻阅 20 个历史案例](warren-buffett/references/case-library.md)

## 快速安装

[下载 ZIP](https://github.com/wuwangzhang1216/warren-buffett-skill/archive/refs/heads/main.zip) 并完整解压，或克隆本仓库。在解压后的目录中运行对应的安装器。

| 系统 | 安装方式 |
| --- | --- |
| macOS | 双击 `Install-Mac.command`，或运行 `bash install.sh` |
| Linux | 运行 `bash install.sh` |
| Windows | 双击 `Install-Windows.cmd`，或运行 `powershell.exe -NoProfile -File .\install.ps1` |

安装器会先校验文件，再把 Skill 装到两款工具的个人技能目录。单工具安装、项目级安装、升级和预检见[安装指南](INSTALL.md)。

## 第一次使用

在 Codex 中以 `$warren-buffett` 开头。在 Claude Code 中将开头换成 `/warren-buffett`。把下面的占位内容换成你想研究的公司。

Skill 的指令、资料和模板使用英文。你可以直接用中文提问，它会默认用你的语言回答。

```text
$warren-buffett 研究 [公司名、交易所、证券代码]。
先读最新财报，标出关键数据的日期与出处。
说明公司怎么赚钱、护城河可能怎样变弱，再估算正常化股东收益。
给出下行、基准、上行三种估值情景。最后写下最强反方证据，以及哪些事实会让你重估。
```

也可以直接从手头的问题开始。

- **看组合。** 把持仓和现金放在一起，检查行业、汇率和同一风险因子的重复暴露，再计算共同冲击的损失。
- **审论点。** 提交一份投资备忘录，找出最脆弱的假设，检查增长成本、股权激励、债务和终值有没有漏算或重复计算。
- **读案例。** 把 See’s Candies、Dexter Shoe 和 Precision Castparts 放在一起，回到决策当时，看看商业质量、买入价格和事后结果如何相互影响。

## 研究资料和工具

- [来源目录](warren-buffett/references/source-catalog.md)与[案例库](warren-buffett/references/case-library.md)收录股东信、监管披露和 20 个历史案例，便于追查原始材料。
- [公司研究备忘录](warren-buffett/assets/investment-memo.md)和[组合审查备忘录](warren-buffett/assets/portfolio-memo.md)把证据、假设与复核条件留在同一份记录里。
- [估值与组合计算器](warren-buffett/references/calculator-methods.md)支持现金流折现、敏感性分析和组合压力测试，使用 Python 3.9+ 标准库。实时财务研究使用客户端可用的数据工具。
- [验证记录](VALIDATION.md)列出计算测试、安装测试和客户端验证范围。

## 参与项目

欢迎补充原始出处、指出计算口径问题，或提交有研究价值的案例。发起 Issue 时，附上相关文件、财务期间或可复现的命令，便于核对。[提交 Issue](https://github.com/wuwangzhang1216/warren-buffett-skill/issues)

项目原创内容采用 [MIT 许可证](LICENSE)。引用的股东信、财报和其他外部材料适用各自的权利条款。

## English quick start

An open-source investment research skill for Codex and Claude Code, based on Warren Buffett’s public record. It covers business quality, owner earnings, valuation, and portfolio risk. [Download the ZIP](https://github.com/wuwangzhang1216/warren-buffett-skill/archive/refs/heads/main.zip), extract it, and run `bash install.sh` on macOS or Linux or `Install-Windows.cmd` on Windows. Invoke `$warren-buffett` in Codex or `/warren-buffett` in Claude Code. The skill can respond in English.
