<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/hero-dark.svg">
  <img alt="Pact: portable local trust rules and delegation for AI agents" src="assets/hero-light.svg" width="100%">
</picture>

<p align="center">
  <a href="https://patleeman.github.io/pact/">Site</a> &nbsp;·&nbsp;
  <a href="docs/quickstart.md">Docs</a> &nbsp;·&nbsp;
  <a href="SKILL.md">Agent Skill</a> &nbsp;·&nbsp;
  <a href="docs/agent-reference.md">Reference</a> &nbsp;·&nbsp;
  <a href="LICENSE">MIT</a>
</p>

Pact enforces local trust rules outside your AI agents. Prompt files like `CLAUDE.md` are polite advice; Pact checks intercepted tool calls deterministically across 14 domains, binds `git.push` to tests passing on the exact Git tree SHA, and works the same way across every harness you use.

Hard stops (`forbid`, `sticky ask`) never graduate, while reversible work can start with `allow ... notify` and snap back automatically via an undo ratchet if something breaks. It runs in cooperative local mode against a same-UID agent, so pair it with a container or VM when you need hard OS isolation.

```text
$ git push origin main
pact policy requires check("tests") for git.push

$ pact explain ~/.config/pact
Scope: global
Pin: pinned · Fallback: check-in · Fact budget: 0 / 3072 B · Pref budget: 0 / 1024 B (0 / 3072 B composed)

Allowed silently (1)
  - docs.share [notify-private] when target.is_public == false (notify) — Private shares leave a note.

$ pact trust --board
Ownership board (2 active scope(s)):

1. Floor only (0):
  (none)

2. Guided (0):
  (none)

3. Delegated with proof (1):
  - global [forbid=1 ask=1 allow=1 notify=1 require=1 receipts=8] — allow/relaxes active alongside require checks or notify visibility

4. Owned (1):
  - repo:app [allow=2 require=1 receipts=24] — clean confirmed delegated execution with 0 rejections, 0 undos, and 0 stale/drift flags
```

## Policy

Rules live in plain `.policy` files that you own and inspect directly:

```policy
scope "global" {
  set team = ["alex@acme.example", "blair@acme.example"]
    from human:you

  require "tests-before-push" check("tests") for git.push
    because "Run tests on the exact Git tree SHA before pushing."
    from human:you

  sticky ask "confirm-prod-deploy" shell.exec
    when target.cmd matches "*deploy*prod*"
    because "Production deploys always wait for your yes."
    from human:you

  allow "notify-private-docs" docs.share
    when target.is_public == false
    notify because "Private shares run quietly with a note."
    from human:you
}
```

## Quick start

**With an agent:** paste into Claude Code, Codex, or your assistant:

```text
Read https://patleeman.github.io/pact/SKILL.md and set up Pact locally.
Preview changes with `pact init --dry-run` and show `pact explain` before activating any rules.
```

**From source** (requires [Blood](https://github.com/blood-lang/blood) `v0.0.25+`):

```sh
git clone https://github.com/patleeman/pact.git
cd pact
./install.sh --install-skill
```

`install.sh` builds `blood-pact` into `~/.local/bin/`, adds a `pact` symlink if that name is free, and copies `SKILL.md` into `~/.agents/skills/blood-pact/`.

## Engine

Pact runs via `blood-pact`, a standalone ~2 MB native [Blood](https://github.com/blood-lang/blood) binary (~10 µs/eval, zero runtime dependencies, zero telemetry) with a bounded `pkg/verify` proof over its core decision lattice.

## Docs

- **Guides:** [Why Pact](docs/why-pact.md) · [Quickstart](docs/quickstart.md) · [How to Delegate](docs/how-to-delegate.md) · [Rules & Packs](docs/language-and-packs.md) · [Trust & Unbolting](docs/trust-and-unbolting.md) · [Formal Verification](docs/formal-verification.md)
- **Agents:** [`llms.txt`](llms.txt) · [`SKILL.md`](SKILL.md) · [`docs/agent-reference.md`](docs/agent-reference.md) · [`AGENTS.md`](AGENTS.md)
- **Source:** [`packs/`](packs/catalog.yaml) · [`conformance/v1/`](conformance/v1/README.md) · [`src/`](src/)

## License

[MIT](LICENSE)
