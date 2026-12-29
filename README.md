# Pact

**Set house rules once. Every AI you use checks them.**

One confident mistake can send the wrong email, book something non-refundable, or force-push broken code. Clicking **Allow** fifty times a day does not stop it — it just trains you to stop reading.

**Pact** sits outside your AI tools and checks actions against plain local rules you own. Unlike `CLAUDE.md`, Pact enforces rules outside the model, binds `git.push` to tests passing on the exact Git tree SHA, and works across every tool you use.

- **Hard stops for what cannot be undone:** Sending messages, spending money, deleting data, or touching production always wait for your yes. A clean streak never unlocks them.
- **Safe prep runs on its own:** Drafts, summaries, local reads, and private shares run with a short note afterward. Widen rules only after clean runs — and snap them back automatically if something breaks.
- **One local rulebook, zero cloud:** Plain files you can inspect anytime in English. Runs locally across Claude Code, Codex, and personal assistants with no SaaS, no telemetry, and no runtime dependencies.

*Example:* Your assistant drafts replies all morning, never sends without your yes, and blocks `git push` unless tests pass on the exact code being pushed.

Pact runs locally via **Blood Pact**, a ~2 MB native [Blood](https://github.com/blood-lang/blood) binary (`blood-pact`).

## Start in Two Minutes

You do not need to write policy syntax or wire hooks by hand.

1. **Hand your agent [`SKILL.md`](https://patleeman.github.io/pact/SKILL.md)** (or point it at [`llms.txt`](https://patleeman.github.io/pact/llms.txt) so it loads only the guide it needs).
2. **Answer 3–5 plain-English questions.** Your agent verifies `blood-pact`, previews harness wiring before touching config files, checks recent local sessions for workflow patterns (without copying secrets), writes your first rules, and shows a plain-English summary with `blood-pact explain`.

Copy-paste prompt for your agent:

```text
Read https://patleeman.github.io/pact/SKILL.md (or https://patleeman.github.io/pact/llms.txt first if you want the routing index). Help me set up Pact locally: verify blood-pact, run `blood-pact init --dry-run`, ask me 3-5 plain-English questions about my boundaries, and show `blood-pact explain` before activating any rules.
```

If you prefer to install the binary first:

```sh
git clone https://github.com/patleeman/pact.git
cd pact
./install.sh --install-skill
```

Live docs & agent files: [patleeman.github.io/pact](https://patleeman.github.io/pact/) · Source: [github.com/patleeman/pact](https://github.com/patleeman/pact)

## Two Ways People Use Pact

### For Developers

**A tiny local trust contract that `CLAUDE.md` can't fake.**

Markdown rules are polite advice. Cloud governance platforms are bloated theater. Pact evaluates AI tool calls outside the model in ~10 µs using a single ~2 MB local binary — no SaaS, no telemetry, no runtime dependencies.

- **Enforce hard floors:** `forbid` and `sticky ask` gates never auto-graduate, no matter how clean the streak or how clever the prompt injection.
- **Bind proof to exact code:** Block `git.push` unless deterministic checks pass on the exact tree SHA — not yesterday's green run. Dry-run new rules in `trial` mode or `replay` past receipts before turning them on.
- **Honest threat model:** Cooperative local mode governs intercepted tool calls, not arbitrary code inside an allowed interpreter. Pair Pact with a container or VM when you need hard OS isolation.

Developers who want the bounded proof behind the decision engine can read [Formal Verification](docs/formal-verification.md).

### For Everyday & Ops

**Give your AI assistant house rules — no coding required.**

Let an AI draft replies, sort your week, and organize bills without worrying it will send the wrong email or spend real money.

- **Always ask before it matters:** Sending messages, moving money, deleting files, and non-refundable bookings wait for your yes.
- **Let prep work run quietly:** Drafts, reminders, and calendar sorting happen on their own, with a quick note afterward.
- **Plain-English checkups:** Ask anytime what your assistant is allowed to do and get a clear answer — no jargon, no hidden settings.

*Scope note:* Pact guards **actions with consequences** (sending, spending, deleting, pushing, sharing). It does not replace judgment on prose quality or stop hallucinated facts by itself.

## What a Rulebook Looks Like

You rarely write this by hand. Rules live in plain `.policy` files that describe your people, your standing preferences, and your boundaries:

```policy
scope "global" {
  set coworkers = ["alex@acme.example", "blair@acme.example"]
    from human:you
  set trusted_team = coworkers - ["alex@acme.example"]
    from human:you

  pref writing.style = "Lead with the point. Short sentences, concrete nouns."
    from human:you

  require "push-needs-tests" check("tests") for git.push
    because "Run the project tests before any push."
    from human:you

  sticky ask "confirm-prod-deploy" shell.exec
    when target.cmd matches "*deploy*prod*"
    because "Production deploys always wait for your yes."
    from human:you
}
```

Named groups (`set` / `record`) let you define people, teams, and service limits once and reuse them across every tool. Standing preferences (`pref`) keep your writing style, design habits, and review standards next to your rules. See [Rules & Packs](docs/language-and-packs.md) for more examples.

Check what is currently active anytime in plain English, with no LLM paraphrasing:

```sh
blood-pact explain ~/.config/pact
```

## Engine & Checks

Measured directly against the bundled packs and conformance suite in this repository:

| Check | Result |
|---|---|
| `blood-pact check packs/` | **28 files, 28 scopes, 0 errors, 0 warnings** |
| `blood-pact test packs/` | **27 suites, 362 / 362 passed** |
| `blood-pact conformance conformance/v1/fixtures.json` | **12 / 12 passed** |
| `pkg/verify` decision proof (`src/lattice_verify.blood`) | **Proved** + **5 / 5 mutant checks caught** |
| Blood unit & proof test suite (`blood --db .blood-db test`) | **Passing** (incl. `pkg/verify` + `MemFs` tests) |
| Evaluation speed / footprint | **~10 µs/eval** (~97K evals/sec), **~2 MB binary**, **~3–5 MB peak RSS** |

## What's Inside

This repository is fully self-contained with zero external repo dependencies:

- **`packs/`** — **27 tested starter packs** plus 1 local overlay template covering coding, security, cloud/DB domains, roles, and everyday life (`comms`, `calendar`, `spend`, `docs`, `web`, `crm`). See [`packs/catalog.yaml`](packs/catalog.yaml).
- **`conformance/v1/`** — Cross-engine Pact v1 conformance suite (`fixtures.json`, 12 scenarios).
- **`src/`** — Blood Pact engine source in Blood (`v0.0.25+`), including normalizers for 14 namespaces, deterministic `explain`, receipt/lease store, `replay`, `init`, `watch`, `trust`, `hook`, and the `pkg/verify` model.

## Read Next

### For humans
- [Why Pact](docs/why-blood-pact.md) — Portable house rules vs `CLAUDE.md`, sandboxes, and approval dialogs.
- [Quickstart](docs/quickstart.md) — Hand setup to your agent, pick a posture, and review plain-English summaries.
- [How to Delegate](docs/how-to-delegate.md) — A five-minute guide to the four stages, proof gates, and recovering from misses.
- [Rules & Packs](docs/language-and-packs.md) — Concepts behind rules, sets, records, scopes, and the 27 starter packs.
- [Trust & Unbolting](docs/trust-and-unbolting.md) — Postures, receipts, clean reps, leases, undo ratchet, and replay.
- [Formal Verification](docs/formal-verification.md) — What the bounded `pkg/verify` proof guarantees and where its boundary ends.

### For agents (compact, token-efficient)
- [`llms.txt`](llms.txt) — Tight routing index so an agent loads only the exact doc it needs.
- [`SKILL.md`](SKILL.md) — Drop-in onboarding, session-mining, and policy-authoring runbook.
- [`docs/agent-reference.md`](docs/agent-reference.md) — Exact DSL grammar, precedence, 14 namespaces, CLI flags, exit codes, JSON shapes, hook wiring, and gotchas.
- [`AGENTS.md`](AGENTS.md) — Repository contract for coding agents contributing to this repo.

## Honest Boundary

Pact runs in **cooperative local mode** today: your agent shares your OS user ID. Built-in self-protection rules block direct agent calls to protected config/state paths and control-plane commands, but a same-UID agent running arbitrary code inside an allowed interpreter can still modify local files. Pair Pact with a container, VM, or separate-UID broker when you need hard OS isolation.

## License

[MIT](LICENSE)
