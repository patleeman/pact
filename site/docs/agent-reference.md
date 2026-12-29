# Blood Pact Agent Reference

Dense machine-oriented specification of what `blood-pact` (`0.1.0`, Pact v1) actually implements. Source of truth: `src/*.blood`.

## 1. Decision Lattice & Precedence

Strict precedence (highest wins):
```
forbid > require_failed > non_relaxable_ask (sticky | ratchet | control-plane) > ask > allow > fallback
```
- `forbid`: absolute; cannot be overridden by child scope, `relaxes`, lease, tier, or stage.
- `require`: evaluated **before** `ask`, `relaxes`, and leases. Unmet → `require_failed` (terminal deny, lease untouched).
- `sticky ask`: non-relaxable (`relaxes_invalid_target`), non-leaseable (`leaseEligible: false`), excluded from `trust --proposals`.
- `ratchet` ask: rule ID prefix `ratchet*` or escalated by undo ratchet; non-relaxable, non-leaseable.
- Control-plane actions (`pact.lease`, `pact.promote`, `pact.demote`, `pact.trust`, `pact.pin` and `.*` sub-actions): non-relaxable, non-leaseable.
- `ask`: lease-eligible unless sticky/ratchet/control-plane. Compound multi-segment shell commands disable leases in v1.
- `allow ... relaxes "<ask-id>"`: binding `allow` only, pinned scope only; waives **one** exact non-wildcard, non-sticky, relaxable `ask` ID. **`expires` is optional** (omitted = permanent standing unbolt; present & past `now_iso` = warning `expired_rule`). Any second unrelaxed matching `ask` still wins.
- `allow ... notify`: optional act-and-notify modifier; effect stays `allow` (lattice unchanged). Syntax: `allow "id" action [when expr] notify because "..." from <scheme>:<id>`. Each matching run records a `notify` receipt event, surfaces in the Claude Code `PreToolUse` hook response (`additionalContext`), and matches `watch --only notify`. Intended as the middle step between `ask` and silent `allow`.
- `trial <effect> ... until <YYYY-MM-DD|Nd|Nh>`: excluded from binding lattice; records counterfactual `wouldEffect`; skips live `check(...)` (`checkStatus: "unevaluated"`).
- `fallback`: most cautious across scope chain wins (`deep-pair` > `check-in`). `deep-pair` → `ask`; `check-in` → `allow` iff engine-attested `reversible == true`.

Scope order: `global -> inherit parents -> requested scope -> extraScopes -> local`.
Pinning default (`is_scope_pinned`): when `--pinned-scopes` omitted, `!starts_with("repo:") && !starts_with("local:")`. Passing `--pinned-scopes a,b` switches to explicit allowlist.

## 2. DSL Grammar Summary

Non-Turing-complete; zero loops/recursion/I/O.
```ebnf
file          := { "scope" string "{" { stmt } "}" } EOF
stmt          := "inherit" string { "," string }
               | "autonomy" ( "deep-pair" | "check-in" ) { clause }
               | "stage_floor" stage_lit { clause }
               | "set" ident "=" set_expr { clause }            (* pinned only; "+" union, " - " diff *)
               | "record" ident "{" { ident "=" value } "}" { clause } (* pinned only; flat *)
               | [ "trial" ] "forbid" [ string ] action_pat { clause }
               | [ "trial" ] [ "sticky" ] "ask" [ string ] action_pat { clause }
               | "allow" [ string ] action_pat { clause } [ "relaxes" string { clause } ]
               | "trial" "allow" [ string ] action_pat { clause }
               | [ "trial" ] "require" [ string ] req_expr [ "for" action_pat ] { clause }
               | "fact" key "=" value [ "when" expr ] [ "unless" expr ] [ "from" src_list ] [ "expires" date ]
               | "pref" key "=" string [ "when" expr ] [ "unless" expr ] [ "from" src_list ] [ "expires" date ]
req_expr      := "check" "(" string { "," ident "=" ( value | path ) } ")"
               | "provenance" | "reviewer" | "replay_diff"
clause        := "when" expr | "unless" expr | "because" string
               | "from" src_list | "expires" date | "until" ( date | int ("d"|"h") )
stage_lit     := "prototype" | "dev" | "staging" | "prod"       (* prototype < dev < staging < prod *)
tier_lit      := "unknown" | "local-small" | "mid" | "frontier" (* unknown < local-small < mid < frontier *)
comp_op       := "==" | "!=" | "<" | "<=" | ">" | ">="
               | "in" | "not in" | "matches" | "within" | "host_in" | "cidr" | "all_in" | "any_in"
```
Removed v0 constructs rejected by parser: `shadow`, `hands-off`, `judge(...)`, `verify_with`, use-count `until`.

### Operators
- `within`: canonical realpath containment (multi-pass percent, overlong UTF-8, fullwidth, `%uXXXX`, backslash, `..;/` matrix-param normalization).
- `host_in`: DNS label boundary (`api.github.com` matches `github.com`; `github.com.evil.com` does not).
- `cidr`: IPv4, IPv6, IPv4-mapped IPv6.
- `matches`: glob (`*`, `?`, `**/`) with multiline dotAll; polynomial-time, not regex.
- `in` / `not in`: exact list membership against `sets.*`, `records.*.*`, or inline lists (`not in` is `not (... in ...)`).
- `all_in` / `any_in`: list/scalar membership supporting exact, `*@domain`, and strict `*.domain` against `sets.*`, `records.*.*`, or inline lists; **fail-closed** (`false` when LHS or RHS empty/missing/undefined).

### Reserved Fact Keys & Budgets
Exact reserved keys: `stage`, `os`, `arch`, `cap`, `caps`, `sets`, `records`.
Reserved prefixes: `repo.`, `env.`, `actor.`, `task.`, `reviewer.`, `provenance.`, `replay_diff.`, `sets.`, `records.`.
Normalizers strip reserved raw keys (`reviewerPassed`, `reversible`, `sideEffects`, `stage`, `actor`, etc.).
UTF-8 value-byte budgets: `fact` ≤ **3072 B** composed; `pref` ≤ **1024 B** single scope / **3072 B** composed.

## 3. Canonical Namespaces (14) — Exact Schema (`src/compiler.blood`)

| Namespace | Registered verbs (`[]` = open) | `target.*` fields & types |
|---|---|---|
| `fs` | `fs.read`, `fs.write`, `fs.delete`, `fs.list`, `fs.move` | `realpath:s`, `relpath:s`, `ext:s`, `exists:b`, `is_symlink:b` |
| `http` | `http.request`, `http.get`, `http.post`, `http.put`, `http.delete` | `scheme:s`, `host:s`, `port:n`, `path:s`, `method:s`, `query_keys:s[]`, `is_loopback:b`, `is_private_ip:b` |
| `net` | open | `proto:s`, `ip:s`, `port:n`, `direction:s` |
| `ssh` | open | `user:s`, `host:s`, `port:n`, `command:s`, `has_port_forward:b`, `has_proxy_cmd:b`, `options:rec` |
| `shell` | `shell.exec` | `argv:s[]`, `bin:s`, `subcommand:s`, `cmd:s`, `cwd:s`, `env_keys:s[]` |
| `git` | open | `repo:s`, `branch:s`, `remote:s`, `force:b`, `paths:s[]` |
| `sql` | `sql.query`, `sql.exec` | `statement:s`, `tables:s[]`, `has_where:b`, `is_destructive:b`, `env:s` |
| `agent` | `agent.fork`, `agent.spawn`, `agent.message`, `agent.send`, `agent.steer`, `agent.read`, `agent.list`, `agent.land`, `agent.respond` | `child_role:s`, `title:s`, `goal:s`, `prompt_words:n`, `prompt_chars:n`, `trigger:s`, `has_user_ref:b`, `has_code_block:b`, `has_regex:b`, `ref_types:s[]` |
| `comms` | `comms.read`, `comms.draft`, `comms.send`, `comms.delete`, `comms.post`, `comms.create`, `comms.update` | `channel:s`, `recipients:s[]`, `domains:s[]`, `recipient_count:n`, `is_public:b`, `has_attachments:b`, `thread_id:s` |
| `calendar` | `calendar.read`, `calendar.create`, `calendar.update`, `calendar.respond`, `calendar.delete`, `calendar.share` | `attendees:s[]`, `domains:s[]`, `attendee_count:n`, `duration_minutes:n`, `is_public:b`, `start_hour:n`, `end_hour:n`, `calendar_name:s` |
| `spend` | `spend.quote`, `spend.hold`, `spend.commit`, `spend.subscribe`, `spend.transfer`, `spend.refund`, `spend.dispute` | `amount_usd:n?`, `currency:s`, `recurring:b`, `merchant:s`, `category:s`, `refundable:b`, `payment_method_change:b` |
| `docs` | `docs.read`, `docs.create`, `docs.edit`, `docs.organize`, `docs.share`, `docs.delete` | `path:s`, `folder:s`, `recipients:s[]`, `domains:s[]`, `is_public:b`, `permission:s`, `sensitivity:s` |
| `web` | `web.navigate`, `web.read`, `web.fill`, `web.submit`, `web.download`, `web.auth` | `host:s`, `url:s`, `action_kind:s`, `is_public:b`, `has_credentials:b` |
| `crm` | `crm.read`, `crm.note`, `crm.update`, `crm.stage_change`, `crm.delete` | `object_type:s`, `field_names:s[]`, `amount_usd:n?`, `is_public:b`, `owner:s` |

(`s`=string, `n`=number, `n?`=omitted when missing so numeric rules fail closed, `b`=boolean, `s[]`=string[], `rec`=record. Unnormalized tools: `reversible: false`, `side_effects: "unknown"`.)

## 4. Lint Codes (`src/linter.blood`, `src/linter_checks.blood`)

Errors: `empty_policy`, `inheritance_cycle`, `unknown_parent_scope`, `reserved_fact_override`, `fact_override_attempt`, `fact_budget_exceeded`, `pref_budget_exceeded`, `unknown_enum_literal`, `conflicting_predicates`, `unknown_target_field`, `unknown_set_ref`, `set_unpinned_scope`, `record_unpinned_scope`, `duplicate_record_field`, `nested_record_forbidden`, `missing_because`, `missing_from`, `invalid_provenance`, `trial_missing_until`, `relaxes_unpinned_scope`, `relaxes_invalid_target`, `secret_detected`.
Warnings: `forbid_weakened`, `unreachable_rule`, `direction_mismatch`, `expired_rule`, `trial_lapsed`, `unconditional_mutating_allow`, `unknown_action_verb`, `regex_in_glob`, `set_vacuous_diff`.

## 5. CLI Subcommands, Flags, Exit Codes & JSON Outputs

Global: `version | --version | -V` → `blood-pact 0.1.0 (Pact v1)` (exit `0`). Unknown cmd → usage (exit `1`).
Env fallbacks: `PACT_CONFIG_DIR` (`~/.config/pact`), `PACT_STATE_DIR` (`~/.local/state/pact/blood-store`).

| Subcommand | Flags & defaults | Exit | Output |
|---|---|---|---|
| `init` | `--posture guided\|check-in\|delegated` (`check-in`), `--home <d>`, `--config-dir <d>`, `--state-dir <d>`, `--repo-dir <d>`, `--harness <csv>`, `--blood-pact-bin <p>` (`blood-pact`), `--now <iso>`, `--dry-run`, `--status`, `--uninstall`, `--json` | `0` ok / `1` err | Text or JSON `{posture,configDir,stateDir,bloodPactBin,dryRun,statusOnly,uninstall,actions[],harnesses[],errors[]}` |
| `check <paths...>` | `--now <iso>`, `--pinned-scopes <csv>` | `0` ok / `1` err | Text summary + `[error\|warning] <code> (<file>:<line>:<col>) <msg>` |
| `eval` | `--action <ns.verb>` (req), `--scope <s>` (`global`), `--files <csv>`, `--raw <json>`, `--facts <json>`, `--cwd <d>`, `--repo-root <d>`, `--now <iso>`, `--env-stage <s>`, `--pinned-scopes <csv>`, `--enforce true\|false` (`true`), `--task-id <id>`, `--tier <t>` | `0` allow / `2` deny/ask / `1` err | JSON `{policyCommit,effect,allowExecution,leaseEligible,leaseReserved,leaseId?,posture,effectiveStage,effectiveTier,segmentCount,errorCode?,matchedRules[],relaxedAskIds[],missingRequirements[],trials[]}` |
| `context` | `--scope <s>` (`global`), `--surface <s>` (`chat`), `--files <csv>`, `--facts <json>`, `--pinned-scopes <csv>`, `--now <iso>` | `0` / `1` | JSON context packet with static/dynamic facts/prefs and byte counts |
| `explain <paths...>` | `--scope <s>`, `--pinned-scopes <csv>`, `--now <iso>`, `--format text\|json` (`text`) | `0` / `1` | Deterministic AST summary (text or JSON; no LLM) |
| `lease <subcmd>` | `grant --task <id> --action <pat> --max-uses <N> [--min-tier <t>] [--scope <s>] [--principal <p>] [--expires <iso>] [--by <who>] [--reason <s>]` \| `list [--task <id>] [--all]` \| `revoke <leaseId>`; `--state-dir <d>`, `--now <iso>` | `0` / `1` | JSON lease object(s) |
| `replay` | `--base <csv>` (req), `--proposed <csv>` (req), `--receipts <path>`, `--state-dir <d>`, `--now <iso>`, `--pinned-scopes <csv>` | `0` ok / `2` forbid weakened / `1` err | JSON blast-radius report incl. `indeterminate`, `blockedByForbidIncrease`, `relaxedDeltas`, `diffHash` |
| `trust` | `--state-dir <d>`, `--config-dir <d>`, `--policy <csv>`, `--scope <s>`, `--min-reps <N>` (`5`), `--board`, `--proposals`, `--stale`, `--stale-days <N>` (`30`), `--sample [N]` (`5` when passed), `--seed <u64>`, `--now <iso>`, `--json` | `0` / `1` | Text or JSON trust report & `relaxes` proposals; `--board` groups each active scope into the 4 rungs (`floor_only`, `guided`, `delegated_with_proof`, `owned`; `--json` returns `{ totalScopes, rungs, scopes }`, leaving `--proposals --json` unchanged); `--stale` adds unused/dormant `relaxes` flags, post-unbolt `undone`/`rejected` incidents, actor model/tier drift, and unguarded high-stakes `allow` rules; `--sample [N]` draws a deterministic stratified sample of N recent `allow` receipts (unbolted `relaxes` hits first, newest `(actor_model, actor_tier)` combos, distinct `(scope, action)` pairs; `--seed` for reproducible draws); plain text ends with 1–2 sentence coaching nudges (JSON stays structured) |
| `watch` | `--state-dir <d>`, `--only <csv>` (`allow\|ask\|forbid\|trial\|relaxes\|notify`; `notify` filters act-and-notify receipts), `--all`, `--once`, `--limit <N>` (`20`), `--poll-ms <N>` (`500`), `--max-events <N>`, `--harness <h>`, `--scope <s>`, `--action-prefix <p>`, `--json` | `0` / `1` | Text stream/snapshot or NDJSON |
| `run <check>` | `--repo-dir <d>` (or `--repo <d>`), `--state-dir <d>`, `--now <iso>` | `0` pass / `2` unapproved or tree mutated / `1` infra err / check's own exit code on failure (`124` on timeout) | Executes explicit argv from `pact.checks.json` directly (no shell); refuses unapproved diffs vs `HEAD` without `human_approval`; stamps `<state-dir>/evidence.json` with candidate Git tree SHA |
| `verify [check]` | `--repo-dir <d>` (or `--repo <d>`), `--state-dir <d>`, `--now <iso>` | `0` pass / `2` unapproved or tree mutated / first failing check's exit code | Runs one named check or all checks in `pact.checks.json` in sorted order and stamps passing tree-SHA records in `<state-dir>/evidence.json` |
| `attest` | `--kind review\|human_approval`, `--repo <d>`, `--tree-sha <sha>`, `--base-tree-sha <sha>` (req for `review`), `--name <n>`, `--registry-digest <d>`, `--passed true\|false`, `--tier <unknown\|local-small\|mid\|frontier>`, `--depth <quick\|standard\|full>`, `--reviewer-thread-id <id>`, `--reason <t>`, `--expires-at <iso>`, `--state-dir <d>`, `--now <iso>`; or `attest list [--state-dir <d>] [--repo <d>] [--kind <k>] [--tree-sha <sha>] [--tier <t>] [--depth <d>]` | `0` / `1` | Records or lists revision-bound `review`/`human_approval` entries in `<state-dir>/evidence.json` (rejects direct `--kind check`) |
| `hook pre-tool-use` (or `hook claude-code`) | `--event pre-tool-use`, `--config-dir <d>`, `--state-dir <d>`, `--scope <s>` (auto `repo:<name>` if defined, else `global`), `--cwd <d>`, `--actor-model <m>`, `--actor-tier <t>`, `--tiers-file <p>`, `--task <id>`, `--request-id <id>`, `--pinned-scopes <csv>`, `--now <iso>`, `--no-store` | `0` structured decision / `2` fatal input or config error | Reads stdin JSON (≤1 MiB) `{tool_name,tool_input?,cwd?,session_id?,task_id?,request_id?,actor_model?,actor_tier?}`; emits Claude Code `hookSpecificOutput` JSON (`permissionDecision: "ask"\|"deny"\|"allow"` with reason/`additionalContext`, exit `0`); computes live ratchet state from `receipts.json` (`undone`/`rejected` tightens scope to `ask` until a newer `approved` outcome); lazily hydrates matching `checks_passed` and `reviewer_passed` from `<state-dir>/evidence.json` (`git.push` verified strictly against `HEAD^{tree}`; ignores payload `base_tree_sha`) |
| `test <paths...>` | (none) | `0` / `1` | Per-suite PASS/FAIL + totals (`27` suites, `362` cases in `packs/`) |
| `conformance <fixtures.json>` | (none) | `0` / `1` | `[01]..[11]` PASS/FAIL (`12` total) |
| `bench [packs-dir]` | `--iters <N>` (`1000`) | `0` / `1` | JSON `{iters,allows,denies,elapsedMs,usPerEval,evalsPerSec}` |

*Not yet in `blood-pact` CLI:* `pin`, `tier`, `promote`, `demote` (use `--pinned-scopes` explicitly when evaluating unpinned `repo:*`/`local:*` scopes).

## 6. Harness Wiring & Hook Mapping

| Harness | Detection path | `init` action | Notes |
|---|---|---|---|
| `claude-code` | `~/.claude/settings.json` | Adds `PreToolUse` (`hook pre-tool-use`) command hook and strips any legacy `blood-pact hook post-tool-use` entry | Preserves unrelated hooks; errors cleanly on malformed JSON |
| `pitchfork` | `~/.local/share/pitchfork/settings.json` | Sets `pact: {mode:"shadow", engine:"blood-pact", configDir, stateDir, command}` | Preserves unrelated keys inside `pact` and root |
| `git` | `<repo>/.git` (`--repo-dir`) | Managed `# >>> blood-pact init >>>` block in `.git/hooks/pre-commit` | Runs `blood-pact check` on staged `*.policy` |
| `codex` | `~/.codex` | `manual` (untouched) | Invoke `blood-pact check` / `eval` directly |
| `opencode` | `~/.config/opencode` | `manual` (untouched) | Invoke `blood-pact check` / `eval` directly |
| `pi` | `~/.pi/agent/sessions/` | Session mining only | Read-only pattern discovery during onboarding |

Claude tool mapping in `hook pre-tool-use`:
- `Bash` → `shell.exec` (then shell normalizer promotes `git`, `ssh`, `http`, `fs`, `sql` where recognized)
- `Read` / `Glob` / `Grep` → `fs.read`
- `Write` / `Edit` / `MultiEdit` / `NotebookEdit` → `fs.write`
- `WebFetch` / `WebSearch` → `http.request` (`method: "GET"`)
- `mcp__<server>__<tool>` → `mcp.<sanitized_server>.<sanitized_tool>`
- Anything else → `tool.<sanitized_name>` (falls into Seam 3: `reversible: false`, `side_effects: "unknown"`)

Hook payloads are secret-redacted (`redact_val_depth`) before receipt storage. Malformed JSON, missing `tool_name`, or missing policy dir fail closed with exit `2`; lint errors and `forbid`/`require_failed` emit structured `deny` JSON (`exit 0`), and `ask`/live undo ratchet emit structured `ask` JSON (`exit 0`).

## 7. Store, Verification & Benchmarks

- Store files under `$PACT_STATE_DIR`: `receipts.json`, `leases.json`, `evidence.json`. Lock: exclusive `O_CREAT|O_EXCL` lockfile; writes: atomic temp + fsync + rename.
- Idempotency: duplicate `request_id` returns existing receipt without double-charging lease. `store_release_lease` recovers pre-dispatch cancellations.
- Policy load order in `hook`: `base-core.policy` (0) → `global.policy` (1) → other `*.policy` (2) → `local.policy` (3).
- Check registry & unified evidence store: `pact.checks.json` maps check names to explicit argv arrays (executed directly without `/bin/sh -c`). Editing binding control-plane files (`pact.checks.json`, `*.policy`, `packs/`) triggers a non-relaxable, non-leaseable `ask` (guidance docs like `AGENTS.md` and `SKILL.md` do not). `blood-pact run <check>` / `verify` refuses to execute or stamp if `pact.checks.json` differs from `HEAD` (or is untracked) without a matching `kind: "human_approval"` digest in `<state-dir>/evidence.json`. Checks bind to the candidate Git tree SHA computed via a temporary `GIT_INDEX_FILE` (`git add -A` + `git write-tree`), so `run -> commit -> push` preserves attestations while any non-ignored file edit invalidates them. Reviews (`kind: "review"`) require matching both `base_tree_sha` and `tree_sha` and accept optional `meta.tier` (`unknown|local-small|mid|frontier`) and `meta.depth` (`quick|standard|full`) so harnesses can escalate from deterministic checks → cheap model spot-checks → frontier full reviews. `hook pre-tool-use` leaves `provenance_valid` and `replay_diff_passed` honestly `false`.
- Verification suite:
  ```sh
  blood --db .blood-db check
  blood --db .blood-db test                      # 70 tests incl. pkg/verify BFS proof + 5 verify.breaks mutants
  blood --db .blood-db build -o blood-pact
  ./blood-pact check packs/                      # 28 files, 28 scopes, 0 errors, 0 warnings
  ./blood-pact test packs/                       # 27 suites, 362/362
  ./blood-pact conformance conformance/v1/fixtures.json  # 12/12
  ```
- Measured baseline: binary **1.9 MB**, `bench packs/ --iters 1000` **~10.3 µs/eval (~97K evals/sec)**, peak RSS **~3.2 MB** (`explain`) / **~5.3 MB** (`bench`).

## 8. Sharp Edge Cases / Gotchas

- `cmd_hook` uses **exit `0`** with structured Claude Code `hookSpecificOutput` JSON for policy `ask`/`deny`/`allow`-notify decisions, and **exit `2`** only for fatal input/config errors; `cmd_replay` uses **exit `2`** only when `blockedByForbidIncrease == true`.
- `flag_val` parsing treats any token starting with `--` as a new flag (`parse_cli_args`), so avoid negative numbers or `--` values without `=`.
- `blood-pact init` embeds `pack:base:core` directly; custom `global.policy` is preserved and never overwritten.
- `spend.amount_usd` and `crm.amount_usd` are **omitted** when missing so numeric comparisons fail closed.
- CmdI downgrades: `$(...)`, backticks, `base64 -d`, and nested interpreters prevent auto-allow even inside allowed tools.
- `packs/roles/orchestrator-handoff.cases.json` uses synthetic placeholder literals (`ent_example_01`, `pg_example_01`) for agent handoff fixture testing.
- Cooperative local mode only: same-UID arbitrary code execution inside allowed interpreters can bypass policy files.
