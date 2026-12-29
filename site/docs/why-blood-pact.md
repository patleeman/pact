# Why Pact

You want one set of house rules for your AI agents — covering what they can do, who they can talk to, and what proof they owe you — that follows you across every tool. No single tool gives you that today.

Flat markdown instructions like `CLAUDE.md` or `AGENTS.md` are polite advice: no schema, no check outside the model, and a busy agent can drift past them. OS sandboxes are all-or-nothing: they cannot tell a draft from a sent email or adjust as an agent earns trust. Ad-hoc hook scripts are fragile string matching that breaks across repos. Per-app approval dialogs lock you into one tool and train you to click **Allow** fifty times a day until you stop reading.

**Pact** sits outside your AI tools and checks actions against one local rulebook you own. It blocks irreversible mistakes, requires passing tests bound to the exact Git tree SHA before `git.push`, and explains every active rule in plain English.

## Five Things Pact Gives You

**1. Hard stops for what cannot be undone.** Sending messages, spending money, deleting data, or touching production always wait for your yes. `forbid` and `sticky ask` rules never auto-graduate, no matter how clean the streak.

**2. Safe prep runs on its own.** Drafts, summaries, local reads, and private shares run with a short note afterward. Clean runs earn narrow relaxations; an undo ratchet snaps trust back automatically the moment something breaks.

**3. One rulebook across every tool.** Named groups (`set` with `+` / `-`) and structured facts (`record`) define your people, projects, and limits once in plain `.policy` files. Membership checks fail closed when data is missing, so empty groups never widen access.

**4. Proof before consequential moves.** Proof climbs in clear stages: deterministic `pact.checks.json` checks bound to the exact Git tree SHA, then a cheap local model spot-check, then a full frontier-model code review, then your sign-off. Dry-run new rules in `trial` mode or `replay` past receipts before turning them on.

**5. Your standards stay beside your rules.** Standing habits — writing style, design rules, and spend caps — live as `pref` and `fact` rules scoped to where they apply, inside strict byte budgets so agent prompts stay lean.

*Scope note:* Pact guards **actions with consequences** (sending, spending, deleting, pushing, sharing). It does not stop hallucinated citations or bad prose judgment by itself.

## Where the Others Fall Short

| Approach | Strength | Gap Pact closes |
|---|---|---|
| **Flat Markdown instructions** (`CLAUDE.md`, `AGENTS.md`, wikis) | Easy to write and share | Polite advice only; no schema, expiry, tree-SHA test proof, or check outside the model |
| **OS sandboxes / containers** | Strong kernel isolation | All-or-nothing access; no clean reps, `sticky ask`, named `set`/`record` groups, or `pref`/`fact` context |
| **Ad-hoc hook scripts** | Quick to hack together | Fragile string matching, hard to audit across repos, no replay or undo ratchet |
| **Per-app approval dialogs** | Built into each tool | Trains you to click Allow; locks trust into one app; forgets your people and limits |
| **Pact** | Portable, deterministic, Git-synced, fast (~10 µs/eval) | Complements sandboxes and prose by enforcing one local rulebook outside the model |

Pact runs in **cooperative local mode** today. It is **not** a kernel sandbox and does **not** replace good prompts. If you allow an interpreter or test runner (`sh`, `python`, `cargo test`), that process runs arbitrary code inside your workspace. Use Pact for intercepted tool decisions, and pair it with a container, VM, or separate-UID broker when you need hard OS isolation.

## Why Blood Pact (the Native Blood Engine)

Policy checks sit on the hot path of every agent tool call. Pact's engine — **Blood Pact** (`blood-pact`) — compiles to a single native [Blood](https://github.com/blood-lang/blood) binary so the runtime stays small and predictable:

- **Self-contained:** One ~2 MB binary with no Node, Python, or C++ runtime to install, no SaaS, and no telemetry.
- **Fast:** ~10 µs per evaluation across all 28 bundled policy files.
- **Explicit about side effects:** Core logic declares algebraic effects (`needs { std.sys.Fs }`), so tests run in memory via `std.sys.MemFs` without touching disk.
- **Auditable:** `blood-pact explain` renders active rules directly from the compiled AST with no LLM paraphrasing.
- **Verified where it counts:** A bounded `pkg/verify` model (`src/lattice_verify.blood`) proves key safety rules of the decision core and catches 5 intentional mutant bugs.

See [Formal Verification](formal-verification.md) for the exact scope and limits of that proof.
