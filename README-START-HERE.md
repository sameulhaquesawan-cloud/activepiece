# Start here — Automation Ops Kit (Claude Code version)

This repo = Activepieces Community Edition (upstream, pinned release, see `docs/UPSTREAM_CHANGES.md`) + our ops kit (`opskit/`, `docs/`, `packages/pieces/custom/`). Upstream files stay unchanged except entries in the patch ledger. Nothing updates from upstream automatically.

## New session or another AI?
Read **`docs/HANDOFF.md`** first, and **`docs/BRANCHES.md`** before any git work (main is the source of truth; merge unmerged `claude/*` branches first): a copy-paste prompt, reading order, machine setup (`opskit/bin/dev-env`) and how to continue. Nothing requires Claude.

## How work happens
- **Local laptop session (default since 3 Dec 2026):** one Claude Code session on the owner's Windows laptop does code, docs and Chrome tasks. **No cloud sessions (claude.ai/code), no Remote Control, no artifacts**: the Claude account is shared with other people (`docs/HANDOFF.md` owner context). Bash checks run in the Docker toolbox: `.\opskit\toolbox\toolbox.ps1` (= `opskit/bin/check --quick`). Work on a `work/<date>-<topic>` branch; at the end of every working day open a PR and the owner merges it into `main` (`docs/BRANCHES.md`).
- **Laptop with WSL2 (optional):** WSL2 Ubuntu + Docker Desktop, repo cloned inside WSL, any AI tool. Run `opskit/bin/dev-env`. Same commands.
- **Cloud session (retired for this project):** `.claude/hooks/session-start.sh` still runs `opskit/bin/dev-env` there, but do not use it while the Claude account is shared.

## Commands (slash skills in `.agents/skills/opskit-*`)
| Command | What it does |
|---|---|
| `/opskit-explore` | Phase 0: install Activepieces CE as it is, explore, fill `docs/EXPLORATION_REPORT.md` |
| `/opskit-start-phase` | Break the next phase into tasks (`docs/tasks/phase-N.md`) |
| `/opskit-next-task` | Do the next task, test, commit |
| `/opskit-verify-phase` | Check the phase against its acceptance criteria |
| `/opskit-security-review` | Security pass over the phase's changes |
| `/opskit-fix-bug` | Reproduce → root cause → fix with a test |
| `/opskit-resume` | Rebuild context in a new session |

## Rules in one breath
Source of truth: `docs/SPEC.md`. Agent rules: `.claude/CLAUDE.md`. Community Edition only — never set `AP_EDITION=ee` or use anything in `packages/ee/` or `packages/server/api/src/app/ee/`. No secrets in git. Upstream remote is fetch-only; upstream GitHub workflow files are deleted from the fork (only `opskit-*` workflows run).
