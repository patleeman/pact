# Rules & Packs

Pact is a portable rulebook for how you want AI agents to work. It covers your people, hosts, and services, your standing preferences and limits, and who gets to do what with what proof. The `blood-pact` CLI (Pact's native Blood engine) reads those files and turns every intercepted tool call into allow, ask, or block. You rarely write policy syntax yourself—describe your intent in plain English and let your agent edit the `.policy` files for you.

> **Are you an agent?** Load [`agent-reference.md`](agent-reference.md) for the exact EBNF grammar, operators, 14 namespace schemas, byte budgets, and lint codes. Or read [`SKILL.md`](../SKILL.md) for the authoring runbook.

## Describing Your World

Three building blocks do most of the work:

- **Sets and records describe who and what.** `set` builds reusable lists of people, hosts, or channels, and `+` / `-` combine or subtract them. `record` groups related fields into one named block. Both live in pinned policy files like `~/.config/pact/people.policy`, and membership checks fail closed when data is empty or missing. Pact never hardcodes corporate org charts or social categories.
- **Preferences and facts carry your standards.** `pref` holds short style and taste notes; `fact` holds concrete numbers like spend caps. Both inject into agent context inside strict byte budgets, so your prompt never bloats.
- **Scopes inherit cleanly.** Global rules set your baseline; repo and personal scopes inherit them without weakening your hard floor. Unpinned `repo:*` and `local:*` scopes cannot relax inherited rules or declare shared sets and records.

## How a Decision Happens

Every decision follows one strict priority order:

```text
forbid  >  require_failed  >  ask  >  allow  >  fallback
```

- **`forbid`** — Hard stop. Nothing overrides it: not a project rule, not a lease, not a relaxation.
- **`require`** — Prerequisite check (like passing tests or independent review). Evaluated *before* asking you, so unmet checks fail closed without nagging for a rubber stamp.
- **`ask`** — Pauses until you approve. Clean reps can earn narrow `allow ... relaxes "<ask-id>"` unboltings (see [Trust & Unbolting](trust-and-unbolting.md)).
- **`allow`** — Silent green light that still logs a receipt.
- **`fallback`** — The posture default for anything unmatched.

Some asks sit above plain `ask` and can never be waived or leased: **`sticky ask`** (you always decide), **ratchet asks** (escalated after undos), and **control-plane asks** (trust, pin, promote, demote, lease management). `trial` rules are dry-run candidates that log what they *would* do without blocking anything.

## An Everyday Example

```policy
scope "global" {
  set family = ["mom@example.com", "dad@example.com"]
    from personal:contacts
  set coworkers = {"*@acme.com"}
    from personal:contacts
  set do_not_auto_reply = family + coworkers
    from personal:boundaries

  record blog {
    handle = "@myhandle"
    platforms = ["x.com", "linkedin.com"]
    max_posts_per_day = 2
  }
    from personal:services

  forbid "never-auto-reply" comms.send
    when target.recipients any_in sets.do_not_auto_reply
    because "Never auto-reply to family or coworkers."
    from personal:boundaries

  ask "confirm-public-post" comms.post
    when target.is_public == true
    because "Confirm anything you publish publicly."
    from personal:boundaries

  pref tone = "Lead with the point. Keep it short."
    from personal:style

  fact spend.daily_cap_usd = 500
    from personal:finance
}
```

Every rule states **what** it guards, **why** it exists (`because`), and **who** added it (`from`).

## A Coding Example

```policy
scope "global" {
  require "push-green" check("project-tests") for git.push
    because "Pushing requires a passing test run first."
    from human:seed

  require "reviewed-before-landing" reviewer for agent.land
    because "Landing agent work needs independent review."
    from human:seed

  sticky ask "confirm-prod-deploy" shell.exec
    when target.cmd matches "*deploy*prod*"
    because "Always confirm production deployments yourself."
    from human:seed

  ask "ask-git-push" git.push
    because "Confirm pushes until clean reps earn the rule back."
    from human:seed

  allow "relax-push-for-a-month" git.push
    when target.force == false
    relaxes "ask-git-push"
    expires 2027-03-20
    because "Temporarily unbolt normal pushes with a revisit date."
    from human:promote

  trial allow fs.write
    until 2027-02-01
    because "Measure write volume before deciding on a real rule."
    from human:seed
}
```

A `relaxes` rule waives exactly one named, non-`sticky`, relaxable `ask` inside a pinned scope. Omit `expires` for a permanent standing unbolt, or set a date to revisit it. `trial` rules run alongside real enforcement and log counterfactuals until you promote or drop them.

## Who × Stakes × Proof

Pact scales trust along three ordered axes:

- **Who.** Actor capability runs `unknown < local-small < mid < frontier` (unknown models default to `unknown`), and relationship sets like `family` or `coworkers` describe the people on the other end.
- **Stakes.** Environment stakes run `prototype < dev < staging < prod` (unknown destinations default to `prod`).
- **Proof.** Verification escalates in tiers: deterministic checks from `pact.checks.json` bound to a Git tree SHA → a cheap or local model quick spot-check → a frontier model full code review → human sign-off. Each tier records evidence, so higher-stakes actions demand stronger proof. See [Trust & Unbolting](trust-and-unbolting.md#proof-ladder-run-verify-attest).

## The 14 Covered Domains

Pact normalizes raw tool calls into 14 objective domains before rules run—and strips spoofable fields like `reviewerPassed` or `reversible` from agent arguments:

- **8 technical domains:** files (`fs`), HTTP (`http`), raw network (`net`), SSH (`ssh`), shell commands (`shell`), Git (`git`), SQL (`sql`), and agent delegation (`agent`).
- **6 everyday domains:** email and chat (`comms`), calendars (`calendar`), purchases and bills (`spend`), shared docs (`docs`), browser actions (`web`), and CRM records (`crm`).

Any tool outside those 14 domains defaults to `reversible: false` and `side_effects: "unknown"`, so one catch-all rule keeps new tools safe automatically.

## The 27 Bundled Starter Packs

All packs live under [`../packs/`](../packs/) and are indexed in [`../packs/catalog.yaml`](../packs/catalog.yaml). Each tested pack ships with paired cases verified by `blood-pact test packs/` (**362 / 362 passing**).

| Tier | Count | Included packs |
|---|---|---|
| **Base** | 7 | `core`, `secrets`, `fs-workspace`, `net-egress`, `ssh-safe`, `git-safe`, `codex-guardian` |
| **Delegation** | 2 | `draft-first`, `verify-before-done` |
| **Domains** | 7 | `sql-guard`, `ios-mobile`, `local-gpu`, `cloudflare`, `stripe`, `supabase`, `aws-mcp` |
| **Roles** | 4 | `solo-builder`, `strict-audit`, `overnight-swarm`, `orchestrator-handoff` |
| **Everyday** | 7 | `comms`, `calendar`, `spend`, `docs`, `web`, `crm`, `compositions` |
| **Overlay template** | 1 | `packs/overlays/local.example.policy` |

`pack:base:core` is the thin safety floor embedded directly inside `blood-pact init`. The everyday packs—like [`packs/everyday/comms.policy`](../packs/everyday/comms.policy)—report objective mechanical facts only; your personal rules, thresholds, sets, and records stay strictly in your own config directory. Role packs like [`packs/roles/orchestrator-handoff.policy`](../packs/roles/orchestrator-handoff.policy) show how delegation hygiene can start as `trial` telemetry before you promote it to real enforcement.
