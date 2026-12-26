<h1 align="center">
  <img src="docs/assets/lean-programming.svg" width="100%" alt="Lean Programming — Release workflow for Claude Code, Antigravity and Codex">
</h1>

<p align="center">
  <a href="#install"><strong>Install</strong></a> &nbsp;·&nbsp;
  <a href="#first-release">First release</a> &nbsp;·&nbsp;
  <a href="#how-it-works">How it works</a> &nbsp;·&nbsp;
  <a href="#resume">Resume</a> &nbsp;·&nbsp;
  <a href="LICENSE">MIT license</a>
</p>

**Turn a queue of plans into reviewed, tagged releases.** Lean Programming gives each plan a fresh agent, runs your project's checks, and asks a second vendor to review the committed changes. When a release finishes, the next one starts automatically.

You choose what can run unattended. **Push is off by default.**

## Install

Pick the CLI that will run your queue. Install **Git, tar and Node.js 20+**. By default, a second CLI handles [independent review](#independent-review). For screenshots, install `uv` and Chromium as shown below.

<details>
<summary><strong>Claude Code</strong> · 2.1 or newer</summary>

```bash
claude plugin marketplace add rakasatria/lean-programming
claude plugin install superpowers@lean-programming
claude plugin install ponytail@lean-programming
claude plugin install caveman@lean-programming
claude plugin install lean-programming@lean-programming
```

</details>

<details>
<summary><strong>Antigravity</strong> · agy</summary>

```bash
git clone https://github.com/rakasatria/lean-programming
agy plugin install ./lean-programming/plugins/lean-programming
```

Install [Superpowers], [Ponytail] and [Caveman] from their upstream projects.

</details>

<details>
<summary><strong>Codex</strong> · experimental</summary>

```bash
codex plugin marketplace add rakasatria/lean-programming
codex plugin add superpowers@lean-programming
codex plugin add ponytail@lean-programming
codex plugin add caveman@lean-programming
codex plugin add lean-programming@lean-programming
```

Set `multi_agent = true` under `[features]` in `~/.codex/config.toml`. This driver hasn't been verified on a full release yet.

</details>

<details>
<summary><strong>Check your machine and set up screenshots</strong></summary>

From a clone of this repository, run the read-only check. It lists available CLIs and flags missing tools.

```bash
bash doctor.sh
```

For releases that change the UI or docs, install Chromium once with `uv`. The runner captures desktop (1440 × 900) and mobile (390 × 844) screenshots. Backend-only releases skip this step.

```bash
uv run --with playwright python3 -m playwright install chromium
```

</details>

The marketplace pins unmodified versions of [Superpowers], [Ponytail] and [Caveman]. Skip the install line for any you already have. These are independent projects.

**Restart your CLI** after installing. If prompted, run `/ponytail full` and `/caveman`.

## First release

Open your agent in the project you want to release. Try this prompt with your own feature idea.

```text
Use the lean-programming skill to add CSV export to the orders page.
Write a spec and a plan with Task N headings, Global Constraints and
Review Focus. Add the plan to the queue and run it. Keep the release local.
```

On the first run, the agent asks for your verification commands, which commands it may run unattended, the merge branch and whether to push. It saves your answers and queue in `.superpowers/state.md`, which stays out of Git. Unlisted state-changing commands stop the run.

**Already have plans?** Point the agent at your plans directory.

```text
Use the lean-programming skill. Queue the plans in docs/superpowers/plans/
in filename order, then run the pending releases one at a time.
```

<details>
<summary><strong>Example plan and queue entry</strong></summary>

Save the plan as `docs/superpowers/plans/orders-csv.md`. Include at least one `Global Constraints` or `Review Focus` heading or labeled bullet. The review script extracts those criteria for the second reviewer.

```markdown
## Global Constraints
Use the same filters and permissions as the orders page.

## Task 1 — Export filtered orders
Add a CSV download and test it with two orders in different months.
- **Review Focus:** When January is selected, the CSV contains only January orders.

## Task 2 — Handle empty results
Return a header row when no orders match.
- **Review Focus:** An empty export still has the same columns as a populated one.
```

The entry under `## Queue` in `.superpowers/state.md` starts like this.

```text
orders-csv | docs/superpowers/plans/orders-csv.md | build | standard | pending
```

Use `gate-only` instead of `build` if the implementation is already committed. Use `high` instead of `standard` for authentication, cryptography, authorization or concurrency changes.

</details>

## How it works

| Stage | What the runner does |
| --- | --- |
| **1 · Build** | Uses smaller models for scouting and mechanical edits. A coding agent implements related tasks in batches. |
| **2 · Verify** | Runs the checks in your project policy. A skipped test suite still needs to run. |
| **3 · Review** | Checks the diff against [seven review pillars]. Reproduces findings with failing tests, fixes the cause and checks the changes again. |
| **4 · Independent review** | Sends a snapshot to a second reviewer **once per release**. Fixes findings with regression tests and reruns the full verification suite. |
| **5 · Release** | Captures screenshots when needed, writes a report, merges locally and creates an annotated tag. Only `push: yes` sends the branch and tag to `origin`. |

### Independent review

The [gate script] exports the reviewed commit without `.git`. A fresh, read-only CLI session checks the snapshot, patch and plan criteria. The fallback runs only if the first CLI cannot produce a review. A request for changes goes back to the runner for fixes.

| Driver | First reviewer CLI | Fallback CLI |
| --- | --- | --- |
| [Claude Code] | `agy` | `codex` |
| [Antigravity] | `claude` | `codex` |
| [Codex] | `claude` | `agy` |

Claude Code and Antigravity have both been used for full releases. Codex coverage is limited to offline gate tests.

<details>
<summary><strong>Choose a reviewer or run with one CLI</strong></summary>

To select one specific reviewer, set `gate-reviewer: claude`, `gate-reviewer: agy` or `gate-reviewer: codex` under `## Project Policy`. This disables automatic fallback.

With only Claude Code or only Codex installed, set `GATE_SAME_VENDOR=1` before starting the CLI to allow a fresh session from the same vendor as a last resort. The new session has no conversation history from the coding agent. The Antigravity driver requires `claude` or `codex`.

For Claude Code, add the environment setting to your project's `.claude/settings.local.json` and restart the session.

```json
{ "env": { "GATE_SAME_VENDOR": "1" } }
```

</details>

## Resume

After a crash or a session change, open the same project and send the following prompt. The agent reads the queue and skips completed releases.

```text
Use the lean-programming skill: continue.
```

| Receipt | What happens next |
| --- | --- |
| `done` | The runner records the commit, tag, tests and screenshot count. The next pending plan starts. |
| `blocked` | The runner shows the failed command or missing permission. Resolve it, then resume. |
| `disputed` | A finding needs a decision or remains unresolved. Record your decision in the project's rule file, then resume. |

Find the review and its `Reviewer-Model` in `docs/superpowers/reviews/`, the release report in `docs/superpowers/reports/` and screenshots in `docs/assets/releases/`.

## Development

Start with the [skill entry point] to see how it selects a driver. The [agent prompts] define the roles. See the [marketplace manifest] for pinned dependencies and the [screenshot script] and [Antigravity runner] for the release tooling.

Run the gate tests from the repository root. They use temporary Git repositories and stub reviewers, so you can run them offline without an agent account.

```bash
node --test plugins/lean-programming/skills/lean-programming/scripts/gate-review.test.mjs
```

[Superpowers]: https://github.com/obra/superpowers
[Ponytail]: https://github.com/DietrichGebert/ponytail
[Caveman]: https://github.com/JuliusBrussee/caveman
[seven review pillars]: plugins/lean-programming/skills/lean-programming/references/seven-pillar-review.md
[gate script]: plugins/lean-programming/skills/lean-programming/scripts/gate-review.mjs
[Claude Code]: plugins/lean-programming/skills/lean-programming/drivers/claude-code.md
[Antigravity]: plugins/lean-programming/skills/lean-programming/drivers/antigravity.md
[Codex]: plugins/lean-programming/skills/lean-programming/drivers/codex.md
[skill entry point]: plugins/lean-programming/skills/lean-programming/SKILL.md
[agent prompts]: plugins/lean-programming/claude-agents/
[marketplace manifest]: .claude-plugin/marketplace.json
[screenshot script]: plugins/lean-programming/skills/lean-programming/scripts/capture-screenshots.py
[Antigravity runner]: plugins/lean-programming/skills/lean-programming/scripts/run_lean_releases.py
