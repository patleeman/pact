# Trust & Unbolting

Pact separates **day-one caution** from **earned speed**. Trust is a lifecycle, not a switch: you start with a posture that matches your comfort level, record every decision in a local receipt store, and unbolt narrow `ask` rules only after clean reps or bounded task leases. When something breaks, an undo ratchet pulls trust back down immediately. Commands run through the `blood-pact` CLI (Pact's native Blood engine).

> **Are you an agent?** Load [`agent-reference.md`](agent-reference.md) for exact flags, exit codes, JSON schemas, and store locking details.

## Starting Postures

Choose a starting posture with `blood-pact init --posture <name>`:

| Posture | Fallback | What it ships | Best for |
|---|---|---|---|
| `guided` | `deep-pair` | Minimal `global` scope asking before unfamiliar actions | First-time setup or high-stakes repos |
| `check-in` *(default)* | `check-in` | `pack:base:core` safety floor; allows reversible in-repo work with receipts; asks on pushes, installs, and external calls | Daily coding with a quiet safety net |
| `delegated` | `check-in` | `check-in` plus pre-approved read-only inspection (`docs`, `comms`, `calendar`, `web`, `crm`, `agent`), `check("project-tests")` before `git.push`, and independent `reviewer` before `agent.land` on non-frontier models | Experienced workflows with verified repos |

## Persistent Receipt & Lease Store

Pact stores receipts and leases as JSON files in `~/.local/state/pact/blood-store/` (or `$PACT_STATE_DIR`):

- `receipts.json` — Authorization decisions, matched rule IDs, `relaxedAskIds`, `trial` verdicts, `actor.tier`, and human outcomes (`approved`, `rejected`, `undone`).
- `leases.json` — Active and historical task-scoped leases.

Updates use an exclusive lockfile (`O_CREAT | O_EXCL`) and atomic temp-file + fsync + rename writes. Retrying the same `requestId` is idempotent and never double-charges a lease. Pre-dispatch cancellations release unused lease reservations.

## Rep-Driven Unbolting (`trust --proposals`)

Every time you approve, reject, or undo an `ask`, the receipt records `(scope, ask_rule_id, actor_tier, human_outcome)`. Inspect accumulated evidence with:

```sh
blood-pact trust
blood-pact trust --proposals --min-reps 5
blood-pact trust --scope repo:app --json
```

`blood-pact trust --proposals` suggests an `allow ... relaxes "<ask-id>"` candidate only when a rule meets **all** of these checks:

1. At least `--min-reps` clean approvals (default: `5`).
2. **Zero** rejections (`rejections == 0`).
3. **Zero** undos (`undos == 0`).
4. Not a `forbid` rule, `sticky ask`, ratchet-generated `ask`, or control-plane rule.

If you accept a proposal, add the pinned `allow ... relaxes "<ask-id>"` rule to your policy. You can omit `expires` for a permanent standing unbolt, or include `expires YYYY-MM-DD` to auto-expire it later.

**`sticky ask` never graduates.** Some gates—production deployments, control-plane actions—always wait for you, no matter how clean the reps. They cannot be relaxed, leased, or proposed for unbolt.

Between a standing `ask` and a silent `allow` there is a middle step: `allow ... notify`. The agent acts on its own, and you get a short note for each run. Skim just those notes with `blood-pact watch --only notify`. `blood-pact trust --board` shows which stage each active scope sits in, from Floor only to Owned. [How to Delegate](how-to-delegate.md) walks first-time delegators through the whole ladder.

## Task Leases (Temporary Relief)

When you want an agent to work through a burst of routine calls without permanently relaxing a rule, grant a short-lived, task-scoped lease:

```sh
blood-pact lease grant \
  --task task-42 \
  --action git.push \
  --max-uses 3 \
  --min-tier frontier \
  --expires 2027-01-02T00:00:00.000Z \
  --reason "Push feature branch fixes during review."

blood-pact lease list
blood-pact lease revoke <lease-id>
```

Lease safety rules:
- **Eligible `ask`s only:** Never bypasses `forbid`, unmet `require`, `sticky ask`, ratchet `ask`, or control-plane `ask`.
- **Tier bound:** A `local-small` or `unknown` subagent sharing `--task` cannot spend a `frontier` lease (`min_tier`).
- **Single-segment only:** Compound shell commands (`a && b`, pipes) cannot consume a lease in v1.
- **Race-safe:** Final-use contention allows exactly one winner (verified by conformance fixture `[08]`).

## Undo Ratchet

If an unbolted or allowed action goes wrong and you mark it `undone`, Pact tracks the regression:

- `blood-pact trust` blocks unbolt proposals whenever `undos > 0` (`has_undos`).
- Under the v1 ratchet model (`normal` → `watch` → `ask`), repeated undos escalate back to a **non-leaseable `ask`**. That blocks plain allows, leases, and standing `relaxes` rules until you intervene.

Undo is the fastest way to lower trust, and the ratchet always moves down before it moves up.

## Stale Rules, Drift Checks & Spot-Checks (`trust`)

`blood-pact trust` keeps your policy honest over time. It never proposes unbolt rules for dangerous cases: `forbid` rules, `sticky ask` rules, ratchet rules, control-plane actions, wildcard actions (`*`), destructive binaries (`rm`, `sudo`, `dd`, `mkfs`, `chmod`, `chown`, `kill`, `pkill`, `shutdown`, `reboot`), or bare shells and interpreters (`bash`, `sh`, `zsh`, `python3`, `node`, and friends).

Check for rules that have drifted out of use:

```sh
blood-pact trust --stale            # flags unused or dormant rules
blood-pact trust --stale --stale-days 60 --json
```

The stale report flags `relaxes` rules that haven't been used in a while (default 30 days), `undone` or `rejected` incidents recorded after an unbolt, and agents whose model or tier has drifted compared to earlier receipts. It also warns about high-stakes `allow` rules (like pushing to a repo or sending money) that still have no required check or review gate.

Spot-check work you've already done:

```sh
blood-pact trust --sample          # spot-checks 5 recent allowed actions
blood-pact trust --sample 20 --seed 42
```

Sampling pulls a deterministic, spread-out set of recent allowed actions—unbolted rules first, then your newest agent model/tier combinations, then distinct scope/action pairs—so you or a reviewer can audit delegated work for silent drift without turning pre-approval prompts back on. Use `--seed` with `--sample` to get the same spot-checks every time. In plain-text mode, `trust` finishes with one or two short coaching nudges; the JSON output stays clean for tools.

## Trial Rules

Not sure a rule belongs in your policy at all? Write it as `trial` first:

```policy
trial ask docs.share
  until 2027-02-01
  because "Measure how often agents share docs before enforcing."
  from human:seed
```

Trial rules log what they *would* have done—without blocking, prompting, or spending a lease—and expire on their own (`until <date>`, `Nd`, or `Nh`). Promote a trial to a real rule when the telemetry justifies it; delete it when it doesn't.

## Offline Replay (`replay`)

Before widening any policy, replay stored receipts against both your current and proposed policies:

```sh
blood-pact replay --base ~/.config/pact --proposed ./proposed-pact --state-dir ~/.local/state/pact/blood-store
```

`replay` reports:
- Exact effect deltas (`ask → allow`, `forbid → allow`, etc.) and a SHA-256 `diffHash`.
- **`indeterminate` counts** when historical receipts have zero matches, when a changed rule was never exercised, or when fields were redacted. Zero historical matches means **unknown impact**, never zero risk.
- Whether the change weakens a `forbid` rule (`blockedByForbidIncrease`).

## Proof Ladder: `run`, `verify`, `attest`

Trust grows on evidence, and evidence climbs a ladder:

1. **Deterministic checks.** `pact.checks.json` maps check names to explicit command arrays (no shell). `blood-pact run <check>` or `blood-pact verify` executes them and stamps a result into `<state-dir>/evidence.json` (alongside `receipts.json` and `leases.json`), bound to the candidate Git tree SHA. Any file edit invalidates the stamp, so `run → commit → push` keeps attestations honest while sneaking in changes breaks them.
2. **Cheap or local model review.** A quick spot-check recorded with `blood-pact attest --kind review` plus optional `--tier` and `--depth` metadata.
3. **Frontier model review.** A full review, recorded the same way with a stronger tier.
4. **Human sign-off.** `blood-pact attest --kind human_approval` for the moments that deserve your own eyes.

Editing binding control-plane files (`pact.checks.json`, `*.policy`, `packs/`) triggers a non-relaxable, non-leaseable `ask`, and `run` / `verify` refuse to execute or stamp if `pact.checks.json` differs from the committed version without a matching `human_approval` record. The rules that guard the guard cannot be unbolted.

## Live Monitoring (`watch`)

Inspect policy decisions as they happen:

```sh
# Live stream of notable events (asks, forbids, trials, relaxes)
blood-pact watch

# One-shot snapshot with filters
blood-pact watch --once --only ask,forbid --limit 20
blood-pact watch --once --all --scope repo:app --json
```

Note on shipped CLI commands: `blood-pact` currently ships `init`, `explain`, `check`, `eval`, `context`, `run`, `verify`, `attest`, `watch`, `trust`, `lease`, `replay`, `hook`, `test`, `conformance`, `bench`, and `version`. Dedicated `pin`, `tier`, `promote`, and `demote` CLI subcommands from the broader Pact v1 spec are not yet implemented in this binary; pass `--pinned-scopes` explicitly when testing unpinned `repo:*` or `local:*` scopes.
