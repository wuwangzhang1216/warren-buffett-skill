# 巴菲特 Skill · 安装与使用

这是一套同时适用于 Codex 与 Claude Code 的 Agent Skill。请先完整解压发布包，保留 `warren-buffett/`、安装脚本与 `SHA256SUMS` 的相对位置。

## 快速安装

**macOS：** 双击 `Install-Mac.command`。如系统未保留可执行权限，或下载保护阻止打开，在终端进入解压目录后运行：

```bash
bash install.sh
```

**Linux：** 在解压目录运行同一条命令。

**Windows：** 双击 `Install-Windows.cmd`。也可以在 PowerShell 中进入解压目录后运行：

```powershell
powershell.exe -NoProfile -File .\install.ps1
```

安装器默认安装到两款工具的个人 Skill 目录，不需要管理员权限、联网或 Python。安装器不会改写全局配置、工具权限、`AGENTS.md` 或 `CLAUDE.md`。若设置了 `CLAUDE_CONFIG_DIR`，Claude 的个人目标目录采用该目录下的 `skills/`。

| 工具 | 默认安装位置 | 调用方式 |
|---|---|---|
| Codex | `~/.agents/skills/warren-buffett/` | `$warren-buffett 分析……` |
| Claude Code | `~/.claude/skills/warren-buffett/` | `/warren-buffett 分析……` |

安装后可直接在对应工具中调用。若未出现，重新开启会话。Codex 也可通过 `/skills` 查找。以上位置与调用方法依据 [OpenAI 官方 Skill 文档](https://learn.chatgpt.com/docs/build-skills) 和 [Claude Code 官方 Skill 文档](https://code.claude.com/docs/en/skills)，核查日期为 2026-12-01。本地个人目录的安装不代表同步到另一台电脑或云端会话。

## 选择安装范围

### macOS / Linux

```bash
# 只安装 Codex
bash install.sh --target codex

# 只安装 Claude Code
bash install.sh --target claude

# 只对某个已存在的项目生效；支持带空格的路径
bash install.sh --project "/path/to/my project"

# 先检查包的完整性和目标路径，不写入任何安装目录
bash install.sh --dry-run

# 旧版或自定义 Codex 环境：明确指定 skills 父目录
bash install.sh --target codex --codex-dir "$HOME/.codex/skills"
```

### Windows PowerShell

```powershell
.\install.ps1 -Target codex
.\install.ps1 -Target claude
.\install.ps1 -Project 'C:\Projects\My Project'
.\install.ps1 -DryRun
.\install.ps1 -Target codex -CodexDir "$env:USERPROFILE\.codex\skills"
```

`--project` / `-Project` 的默认目标分别为项目中的 `.agents/skills/` 和 `.claude/skills/`。自定义参数 `--codex-dir` / `-CodexDir`、`--claude-dir` / `-ClaudeDir` 接受 **skills 父目录**，安装器会在其下创建 `warren-buffett/`。相对路径以运行命令时的工作目录为基准。

当前 Codex 官方文档列出 `.agents/skills`；如你的旧版环境实际使用 `.codex/skills`，使用明确的自定义参数。不要为了兼容而把同名 Skill 同时复制进多个会被同一工具扫描的目录。

## 完整性、升级与恢复

每次安装前，脚本检查 `SHA256SUMS` 中的文件摘要，并确认所有 Skill 内容都在清单中。检查失败即停止。摘要用于检测文件损坏或改动，不等于发布者数字签名。

再次运行时，如果目标内容完全相同，会显示 `Already up to date`。如果不同，先完成临时复制，再把整个旧版移到扫描目录之外的备份位置，最后切换新版。每个目标独立完成；如果后一个目标失败，前一个已成功的安装仍然保留。

默认备份位置为：

- Codex：`~/.agents/skill-backups/warren-buffett/<UTC 时间与唯一后缀>/`
- Claude Code：`~/.claude/skill-backups/warren-buffett/<UTC 时间与唯一后缀>/`

项目或自定义安装使用 `skills` 父目录旁的 `skill-backups/`。终端会打印准确路径。正常脚本错误会尝试恢复当前目标的旧版；突然断电或强制终止时，按打印的路径手动恢复。备份不会自动删除。

需要卸载时，只移走安装器打印的 `warren-buffett/` 目录即可；保留备份便于恢复。需要回退时，先把当前版本移出 Skill 扫描目录，再把选定备份目录移回原来的 `warren-buffett/` 位置。

为了避免写入意外位置，安装器拒绝目标路径、现有 Skill 或发布内容中的符号链接；Windows 也拒绝 junction/reparse point。请改用真实路径。

## 系统阻止脚本时

- **macOS：** 若 Finder 提示无执行权限，使用 `bash install.sh`。若系统或组织策略仍然阻止，按系统提示审阅该文件；安装器不会更改 Gatekeeper 设置。
- **Windows：** 安装器不会修改 PowerShell 的执行策略。如果 `RemoteSigned` 因下载标记而拦截，审阅脚本后可以仅解除这个文件的下载标记，再重试：`Unblock-File -LiteralPath .\install.ps1`。若组织策略禁止运行脚本，请遵循组织要求，或手动复制整个 `warren-buffett/` 目录到允许的 Skill 目录。不要更改全局执行策略。
- **旧会话未显示 Skill：** 新开会话，并确认安装器输出的路径与该客户端的实际 Skill 搜索目录一致。

## 运行要求与验证边界

Skill 的指令、资料和模板可直接使用；内附计算脚本需要 Python 3.9 或更新版本以及标准库。安装器不会自动安装 Python。获取实时财报、价格或持仓还需要宿主 Agent 已有的联网或数据工具。

发布流程已在 Linux/Bash 的隔离项目目录中验证安装、重复安装、替换备份、含空格和中文的路径、完整性失败、符号链接拒绝与失败回滚。另在 macOS 自带 Bash 3.2 上验证了完整解压包的安装、重复安装和校验。Windows PowerShell 5.1 安装器尚未实机运行。详细结果见 [验证记录](VALIDATION.md)。

共享核心采用 [Agent Skills 开放规范](https://agentskills.io/specification)。安装包不依赖 Claude 专用 hook、模型配置或自动授权设置。

## 建议的第一次使用

把下面任一段粘贴到已安装的工具。Codex 用 `$warren-buffett`，Claude Code 将开头换成 `/warren-buffett`。公司名称、金额和组合资料由你替换。

```text
$warren-buffett 分析这家企业：[公司名、交易所、证券类别]。
先查最新一手资料，再分析商业模式、护城河、管理层、正常化股东收益、
下行/基准/上行情景、安全边际和最强反方。注明日期和缺失信息。
没有证据的参数不要编造；最后给观察条件和会改变结论的事实。
```

```text
$warren-buffett 审查我的组合：[持仓、金额、币种、备用现金、负债、资金期限]。
重点找穿透重复、行业和收入来源共振、汇率与流动性风险。
请在共同压力情景下计算损失，不按伯克希尔13F机械复制权重。
```

```text
$warren-buffett 审核我的投资论点：[粘贴论点]。
给最强反对意见，找会推翻结论的证据，并检查估值中的增长成本、SBC、
资本开支、债务桥接和终值。把事实、假设、推断分开。
```

```text
$warren-buffett 我买的股票下跌了30%，现在想补仓：[背景]。
帮我区分价格变化、基本面变化、融资约束和情绪影响，
用原始投资论点决定下一步该核验什么。
```

```text
$warren-buffett 用See’s、Dexter和PCC三个案例解释：
好企业、低价企业和好投资分别需要哪些条件？
保留当时背景与失败教训，给出可以用于新企业的检查问题。
```

## 包含什么

- `SKILL.md`：按任务选择材料的入口，以及从证据到判断的执行协议。
- `references/`：方法演变、商业质量、会计估值、行业差异、组合风险、心态治理、20个案例、流程检查、来源目录与计算器说明。
- `assets/`：公司/组合备忘录、证据账本、决策日志、观察清单和虚构计算样例。
- `scripts/`：标准库估值计算器、组合压力测试和数学验证用例。
- `agents/openai.yaml`：Codex界面标题、简介和默认调用提示。

历史知识可离线阅读；实时研究使用宿主已有的数据工具。本包没有额外API密钥、自动下单、后台任务、远程脚本或收益保证。需要解释来源时，直接要求Agent输出原始链接、财年和页码。
