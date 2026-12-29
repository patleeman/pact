# Quickstart

Pact is designed so your AI agent does the setup and policy editing. You only answer a few plain-English questions and review the resulting permission summary. It runs locally through the `blood-pact` CLI (its native Blood engine).

> **Are you an agent?** Stop reading this guide and load [`../SKILL.md`](../SKILL.md) for onboarding or [`agent-reference.md`](agent-reference.md) for exact syntax, CLI flags, exit codes, and hook formats.

## 1. Install the Binary

From a clone of this repository:

```sh
# Preview what will happen without writing files
./install.sh --dry-run

# Build and install to ~/.local/bin/blood-pact (plus SKILL.md for local agents)
./install.sh --install-skill
```

`install.sh` requires the Blood compiler (`blood` v0.0.25+) when building from source. If you already have `blood-pact` installed on `PATH`, skip this step.

## 2. Hand Setup to Your Agent

Point your coding or personal agent at [`../SKILL.md`](../SKILL.md). Your agent will:

1. Verify `blood-pact` works on your machine.
2. Run a dry-run preview of harness wiring and ask before changing any config file.
3. Scan recent local sessions (Claude Code, Codex, Pi, or Pact receipts) for workflow patterns—without copying secrets or private message bodies.
4. Give you a 30-second plain-English tour and ask 3–6 tailored questions. One question covers how you want judgment-based rules reviewed, and the proof ladder your agent will follow: deterministic `pact.checks.json` checks bound to the exact Git tree SHA first, then a cheap or local model spot-check, then a frontier-model full review — with human check-in or a periodic cleanup sweep for the soft spots.
5. Write your first policy rules, named sets, and service records, verify them with `check` and `replay`, and show you the plain-English permission card.

## 3. Pick Your Starting Posture

Your agent will ask which posture fits day one:

- **`guided`** — Most cautious. Unfamiliar actions pause for approval.
- **`check-in` *(default)*** — Quiet safety floor underneath. Routine reversible repo work runs with receipts; pushes, installs, and external calls pause.
- **`delegated`** — `check-in` plus pre-approved read-only inspection (`docs`, `comms`, `calendar`, `web`, `crm`, `agent`), required tests before `git.push`, and required independent review before `agent.land` on smaller models.

Detected harnesses are wired safely without overwriting unrelated hooks or malformed JSON:
- **Claude Code** — adds a `PreToolUse` hook only (and cleans up any legacy `PostToolUse` hook without touching unrelated hooks). Run repository checks via `blood-pact run <check>` using your repo's `pact.checks.json`.
- **Pitchfork** — adds a shadow engine entry.
- **Git** (when you point at a repo) — adds a pre-commit check on staged `.policy` files.
- **Codex / OpenCode** — detected and left untouched until invoked directly.

## 4. Review Your Permission Card

Anytime you want to check what an agent can and cannot do, ask your agent to run `blood-pact explain` (or run it yourself). The output comes straight from the compiled policy—no LLM guessing:

```sh
blood-pact explain ~/.config/pact
```

It groups rules into clear buckets:
- **Allowed silently** — routine safe actions.
- **Pauses for approval** — actions behind `ask` or permanent `sticky ask`.
- **Never allowed** — hard `forbid` blocks.
- **Context & budgets** — durable facts and preferences injected into agents.

## 5. Day-2 Check-Ins

As you work, a few simple check-ins keep rules tuned to your comfort level:

- **See recent activity:** `blood-pact watch --once`
- **Spot asks ready to unbolt:** `blood-pact trust --proposals`
- **Clean up old rules and spot-check work:** `blood-pact trust --stale --sample`
- **Test changes against history:** `blood-pact replay` re-runs proposed rules against past receipts before anything goes live.

Ask your agent to apply only the changes you approve, and re-run `blood-pact explain` so you see the exact before/after difference.

Next: [How to Delegate](how-to-delegate.md) for the day-two ladder, or [Rules & Packs](language-and-packs.md) and [Trust & Unbolting](trust-and-unbolting.md) for the details.
