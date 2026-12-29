# Formal Verification & Testing

Pact is built to be handed real work, and quiet proof is what makes that safe. Its native Blood engine (**Blood Pact**, `blood-pact`) keeps the core decision rules small enough to check exhaustively, so when you delegate more, the floor does not shift. This page describes what is proven, what is tested, and—just as importantly—where the boundary of each check honestly lies.

The engine combines three complementary checks: a bounded **`pkg/verify` explicit-state BFS proof**, **algebraic-effect unit tests** over an in-memory filesystem (`std.sys.MemFs`), and the shared **Pact v1 cross-engine conformance suite** (`conformance/v1/fixtures.json`).

> **Are you an agent?** Load [`agent-reference.md`](agent-reference.md) for the exact verification command matrix and runtime invariants.

## 1. What `pkg/verify` Proves

`src/lattice_verify.blood` encodes the abstract decision transition model mirroring `eval_single_action`, and `src/lattice_verify_tests.blood` explores it exhaustively with Blood's `verify` package (`max_states: 100,000`, `max_depth: 8`, rule-addition transition depth `3`).

The proof verifies **7 invariants** across all reachable states:

1. **`forbid_strict_monotone`** — `forbid` cannot be weakened or bypassed by any rule, `relaxes`, permanent `relaxes`, or lease.
2. **`require_failed_beats_ask_and_relaxes`** — Unmet `require` beats `ask`, `relaxes`, permanent `relaxes`, plain `allow`, and leases.
3. **`non_relaxable_ask_protected`** — `sticky ask`, ratchet `ask`, and control-plane `ask` are never waived (even by permanent `relaxes`) and never lease-eligible.
4. **`other_ask_stays_enforced`** — A second unrelaxed `ask` still wins even when a valid or permanent `relaxes` waives a named `ask`.
5. **`plain_allow_never_relaxes_ask`** — Plain `allow` and unpinned `relaxes` never waive a matching named `ask`.
6. **`allow_exec_matches_folded`** — `allow_exec` is `true` if and only if the folded effect is `Allow`.
7. **`step_monotonicity`** — Individual transitions never lower decision rank on protected rules, and `trial` / invalid / unpinned `relaxes` actions never alter the folded effect or `allow_exec`.

## 2. The 5 Mutant Checks (`verify.breaks`)

A proof is only as honest as its failure modes. `src/lattice_verify_tests.blood` injects 5 intentional bugs and asserts that `verify.breaks` catches every single one:

| Mutant name | Bug injected | Caught by |
|---|---|---|
| `plain_allow_overrides_forbid` | Plain `allow` forces `Allow` over `forbid` | `forbid_strict_monotone`, `step_monotonicity` |
| `relaxes_weakens_protected_rules` | `relaxes` clears `require_failed`, `sticky`, ratchet, control-plane, or other `ask`s | `require_failed_beats_ask_and_relaxes`, `non_relaxable_ask_protected`, `other_ask_stays_enforced` |
| `ask_masks_unmet_require` | The v0 bug where a matching `ask` masks an unmet `require_failed` | `require_failed_beats_ask_and_relaxes`, `step_monotonicity` |
| `permanent_relaxes_weakens_sticky_ask` | Permanent (no-expiry) `relaxes` waives a `sticky ask` | `non_relaxable_ask_protected`, `step_monotonicity` |
| `unpinned_relaxes_activates` | Unpinned-scope `relaxes` activates and waives a named `ask` | `plain_allow_never_relaxes_ask`, `step_monotonicity` |

## 3. Algebraic Effects & `MemFs`

The engine declares OS dependencies explicitly using Blood's algebraic effect system (`needs { std.sys.Fs }`, `std.sys.Clock`, `std.sys.Env`, `std.sys.Stdio`).

Unit tests swap out the real filesystem with `provide { std.sys.MemFs } { ... }`:
- Zero temp files or side effects during test runs.
- Deterministic tests for `init` (all 3 postures, idempotency, malformed JSON handling, `--uninstall`), `watch --once`, `trust` safety guards, store lock/idempotency/release, and policy evaluation.
- Concurrency race tests run directly inside `provide { std.tasks.PoolTasks }`.

Run the full Blood test suite (including the `pkg/verify` proof and 5 mutant checks):

```sh
blood --db .blood-db test
```

## 4. Honest Boundary: Proof vs Fuzzing & Runtime

The `pkg/verify` model is valuable **and strictly bounded**. It proves **only** the abstract transition logic in `src/lattice_verify.blood` for depth-3 rule combinations.

| Concern | Covered by `pkg/verify`? | How Pact covers it |
|---|---|---|
| Abstract lattice precedence (`forbid > require_failed > ask > allow`), `sticky ask`, bounded `relaxes`, lease eligibility | **Yes** | `src/lattice_verify.blood` + 5 `verify.breaks` mutants |
| Lexer, parser, AST compilation, and static lint codes | No | `blood-pact check packs/` + unit tests + conformance `[02b]`, `[06]` |
| Path/URL/shell normalization, reserved-key stripping, CmdI downgrades | No | `blood-pact test packs/` (362 cases) + conformance `[01]`, `[02a]`, `[05]`, `[07]` + differential fuzzing against Node Pact |
| Persistent store locking, atomic writes, final-use lease races | No | `src/store_tests.blood` (`PoolTasks` races) + conformance `[08]` |
| Offline replay `indeterminate` accounting | No | Conformance `[09]` + store unit tests |
| Same-UID bypass via allowed interpreters or host config edits | No | **Out of scope in cooperative local mode.** Requires OS isolation (container, VM, or separate-UID broker). |

Always read the proof alongside the 12/12 conformance suite (`conformance/v1/fixtures.json`) and 362/362 pack tests (`packs/`).
