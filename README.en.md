[简体中文](README.md) · **[English](README.en.md)**

![Warren Buffett Investment Research cover with dark green type and an open ledger on warm paper](docs/images/banner-en.jpg)

# Research investments from a business owner’s perspective

**Warren Buffett Investment Research** is an open-source skill for **Codex** and **Claude Code**. It turns the methods documented in Buffett’s shareholder letters and public record into a repeatable research process. Start with how the business makes money and how much cash it can generate for owners. Then ask what price leaves room for error and what evidence would overturn the thesis.

[Install the skill](#installation) · [Try a company review](#first-use) · [Browse 20 historical cases](warren-buffett/references/case-library.md)

## Installation

Download and fully extract the ZIP, or clone this repository. Run the installer from the extracted or cloned directory. [Download the ZIP](https://github.com/wuwangzhang1216/warren-buffett-skill/archive/refs/heads/main.zip)

| System | Install |
| --- | --- |
| macOS | Open `Install-Mac.command` or run `bash install.sh` |
| Linux | Run `bash install.sh` |
| Windows | Open `Install-Windows.cmd` or run `powershell.exe -NoProfile -File .\install.ps1` |

The installers verify the package offline and install it for both clients by default. Codex uses `~/.agents/skills/warren-buffett/`. Claude Code uses `~/.claude/skills/warren-buffett/` or the `skills` directory under `CLAUDE_CONFIG_DIR` when that variable is set. Open a new session if the skill does not appear.

| Option | macOS and Linux | Windows PowerShell |
| --- | --- | --- |
| Install for one client | `bash install.sh --target codex` | `.\install.ps1 -Target codex` |
| Install for an existing project | `bash install.sh --project "/path/to/project"` | `.\install.ps1 -Project 'C:\Projects\Demo'` |
| Check files and preview destinations | `bash install.sh --dry-run` | `.\install.ps1 -DryRun` |

Use `claude` in place of `codex` to install for Claude Code only. To upgrade, run the same installer with the new package. It backs up the previous version outside the skill search directories and detects an identical installation. [Detailed installation guide in Chinese](INSTALL.md)

## First use

Start with `$warren-buffett` in Codex or `/warren-buffett` in Claude Code. Replace the placeholders with the company you want to research. The skill responds in your language by default.

```text
$warren-buffett Research [company, exchange, ticker].
Start with the latest financial statements and give the dates and sources for key figures.
Explain how the business makes money and how its moat could erode, then estimate normalized owner earnings.
Build downside, base, and upside valuations. Identify the strongest evidence against the thesis and the facts that would prompt a reassessment.
```

You can also start with a question you already have.

- **Review a portfolio.** Look across holdings and cash for shared industry, currency, and other risk exposures. Estimate the loss if those risks materialize together.
- **Challenge a thesis.** Give the skill an investment memo to find the weakest assumption and check whether growth costs, stock-based compensation, debt, or terminal value were omitted or counted twice.
- **Study a case.** Compare See’s Candies, Dexter Shoe, and Precision Castparts using the information available at the time. Examine how business quality and purchase price shaped the outcome.

## Research resources and tools

- Trace evidence back to shareholder letters and regulatory filings, or study 20 historical cases. [Source catalog](warren-buffett/references/source-catalog.md) · [Case library](warren-buffett/references/case-library.md)
- Keep evidence, assumptions, and conditions for review in one place. [Investment memo](warren-buffett/assets/investment-memo.md) · [Portfolio memo](warren-buffett/assets/portfolio-memo.md)
- Run discounted cash flow, sensitivity analysis, and portfolio stress tests with the Python 3.9+ standard library. Live research uses the data tools available in your client. [Calculator methods](warren-buffett/references/calculator-methods.md)
- Review what was tested. The verification record covers 34 calculator tests, Linux and macOS installation, and project upgrades. Windows PowerShell and the Claude Code client are pending runtime verification. [Verification record in Chinese](VALIDATION.md) · [Skill instructions](warren-buffett/SKILL.md)

## Contributing

Corrections, primary sources, and well-documented cases are welcome. Include a file, reporting period, or reproducible command so others can check your contribution. [Open an issue](https://github.com/wuwangzhang1216/warren-buffett-skill/issues)

Original project content is available under the MIT License. Linked shareholder letters, filings, and other external materials retain their own rights. [MIT License](LICENSE)
