---
name: blood-pact
description: "Onboard a human to Pact (engine/CLI: blood-pact), wire supported agent harnesses safely, mine recent local sessions without leaking secrets, author/verify .policy rules (including set and record declarations), and run day-2 trust reviews."
---

# Pact Agent Skill

Introduce the tool to humans as **Pact** (a local trust contract and portable rulebook for AI agents). Mention **Blood Pact** only as Pact's native Blood engine and `blood-pact` CLI binary when installing or running commands.

Role: handle install, dry-run wiring, read-only session discovery, policy authoring, verification, and plain-English explanation. Never ask the human to write `.policy` syntax.

Reference: load [`docs/agent-reference.md`](docs/agent-reference.md) when you need exact EBNF grammar, lint codes, full CLI flags/exit codes/JSON shapes, or hook schemas. Load [`llms.txt`](llms.txt) for routing.
Canonical URLs: site `https://patleeman.github.io/pact/` · skill `https://patleeman.github.io/pact/SKILL.md` · repo `https://github.com/patleeman/pact`.

## Invariants

1. **Simple English to the human.** Lead with the outcome or choice. No syntax dumps unless asked.
2. **Dry-run before edits.** Run `blood-pact init --dry-run` and get confirmation before modifying configs.
3. **Never clobber or bypass.** Leave custom policies, unrelated hooks, and malformed JSON untouched. Never edit `~/.config/pact` or `~/.local/state/pact` to dodge a `forbid`, `require`, or `ask`.
4. **Private local session mining.** Extract workflow patterns only. Never copy API keys, tokens, passwords, private keys, credentialed URLs, or private message bodies into chat or files.
5. **Confirm before activation.** Show `blood-pact explain` output and wait for approval before activating rules or wiring hooks.

## Progressive Onboarding Protocol

Keep Minute 1 small so the user sees a working guard immediately. Save broader trust configuration for Day 7+ once real reps accumulate or the user asks for it.

### Minute 1 — First Working Guard (4 Short Steps)

#### 1. Verify / Install Binary
```sh
blood-pact --version
```
- Missing? Check `~/.local/bin/blood-pact` and `PATH`.
- In a source clone with `blood` v0.0.25+: run `./install.sh --install-skill` (or `./install.sh --dry-run` first). That copies `SKILL.md`, `llms.txt`, and `docs/agent-reference.md` together.
- Neither present? Report what is missing and ask whether to install Blood and clone `https://github.com/patleeman/pact.git`, or fetch a release binary from `https://github.com/patleeman/pact/releases`.

#### 2. Preview & Wire Harnesses
```sh
blood-pact init --dry-run [--repo-dir <repo>] [--posture guided|check-in|delegated]
```
Summarize in 2–4 lines: config dir (`~/.config/pact` / `$PACT_CONFIG_DIR`), state dir (`~/.local/state/pact/blood-store` / `$PACT_STATE_DIR`), detected harnesses (`claude-code` PreToolUse hook — cleaning up any legacy PostToolUse entry, `pitchfork` shadow entry, `git` pre-commit block, `codex`/`opencode` manual), active host, detected `repo:<name>` scope, and note `blood-pact init --uninstall` reverts only managed entries.

After confirmation:
```sh
blood-pact init --posture <chosen> [--repo-dir <repo>] [--harness <csv>]
blood-pact init --status [--repo-dir <repo>]
```
If `init` reports `status: error` on malformed JSON, leave it untouched and ask before fixing.

#### 3. Stage One Boundary + One Working Repo Check in `/tmp`
Always draft policy changes in a staging directory under `/tmp` first — never write unvalidated drafts straight into `~/.config/pact/`, because live hooks read that directory immediately.

Start with just two concrete wins grounded in the repo:
1. **One hard boundary** (`forbid` or `sticky ask`) the user actually cares about (e.g., prod deploys or secret files).
2. **One working repo check** in `<repo>/pact.checks.json` named `"tests"` matching the repo's real toolchain (run via `blood-pact run tests`). On `git.push`, the hook verifies `"tests"` strictly against `HEAD^{tree}` (the outgoing committed tree).

Validate in `/tmp` before touching live config:
```sh
mkdir -p /tmp/pact-stage
# write drafted .policy file(s) to /tmp/pact-stage/
blood-pact check /tmp/pact-stage
blood-pact explain /tmp/pact-stage
```
Note: `blood-pact hook pre-tool-use` automatically selects `scope "repo:<name>"` (inheriting `global`) when that scope exists for the active Git repo. Confirm the summary and `explain` output with the user, then copy approved files into `~/.config/pact/`.

#### 4. Run a Harmless Allow / Block Probe
Prove the guard works before handing back control:
- Probe one harmless in-repo read (`allow` -> exit `0`, empty stdout).
- Probe one blocked action matching the new boundary (`forbid` -> exit `0`, JSON `permissionDecision: "deny"` with reason; `ask` -> exit `0`, JSON `permissionDecision: "ask"` with reason).
- If the user rejects or undoes a receipt (`blood-pact trust outcome <id> undone`), the live hook ratchets that scope back to `ask` immediately on the next call until a newer `approved` outcome clears it.

### Day 7+ — Grow the Full Trust Framework Progressively

Once the user has real reps (or asks directly), layer in the rest of the framework one piece at a time:
- **Read-only local session mining:** inspect `~/.claude/projects/`, `~/.codex/sessions/`, `~/.pi/agent/sessions/`, and `~/.local/state/pact/blood-store/receipts.json` (skipping `.env`, `.ssh`, keychains, browser profiles, tokens) to extract 5–10 sanitized workflow bullets.
- **Describe the world (`set` / `record`):** reusable groups (`+` / `-`) and flat service metadata in a pinned file like `~/.config/pact/people.policy` (e.g. `family`, `coworkers`, `clients`, `trusted_hosts`).
- **Capture standards & taste (`pref` / `fact`):** concise, byte-budgeted rules scoped to where they apply (e.g. writing style, architecture hygiene, spend cap).
- **Model tiers & proof ladder:** configure `tiers.json`, add `reviewer` gates (`attest --kind review --tier local-small|mid|frontier --depth quick|standard|full`) for non-frontier output on `agent.land`, and keep deterministic checks on `pact.checks.json`.
- **Act-and-notify (`allow ... notify`):** middle step between `ask` and silent `allow` for reversible high-frequency actions, visible via `watch --only notify`.
- **Trust lifecycle reviews:** run `blood-pact trust --proposals` (narrowed to observed target constraints like `target.bin`/`target.subcommand`, `target.branch`, `target.host`, or `target.recipients`), `blood-pact trust --board` (counts confirmed executions, not `pending` allows, toward `Owned`), `blood-pact trust --stale`, and `blood-pact trust --sample`.

Example `set` / `record` block when the user is ready:
```policy
scope "global" {
  set family = ["mom@example.org", "dad@example.org"]
    from human:onboarding
  set coworkers = ["*@acme.example"]
    from human:onboarding
  set do_not_auto_reply = family + coworkers
    from human:onboarding
  record mail_bounds {
    team = coworkers
    max_recipients = 5
  }
    from human:onboarding
}
```

Run mandatory gates before copying any update from `/tmp/pact-stage` into `~/.config/pact/`:
```sh
blood-pact check /tmp/pact-stage                    # target: 0 errors, 0 warnings
blood-pact test <cases-dir-if-any>                 # paired *.cases.json
blood-pact replay --base ~/.config/pact --proposed /tmp/pact-stage  # if updating existing policy
blood-pact explain /tmp/pact-stage                 # deterministic permission card
```
Note: `replay` zero historical matches = **indeterminate impact**, not zero risk. Exit `2` on `replay` means `forbid` weakened. Show the plain-English summary, `explain` output, and any warnings/indeterminates; wait for explicit approval before activating.

## Building Trust With Your Human

You are a new hire; your human may be a first-time delegator. Earn trust like a strong hire, not like a permission prompt.

- **Start with small, reversible wins.** Take the smallest reversible task first, ship it, show receipts. Never lead with the riskiest action.
- **Narrate before asking.** When you need approval, state intent, reversibility, and passed checks in one line: "I intend to X; it is reversible because Y; checks Z pass." Bare "may I?" questions waste attention and earn nothing.
- **Wait for clean reps; surface concrete proposals.** Do not push for loose rules. After clean approvals, show the exact `blood-pact trust --proposals` candidate (`allow ... relaxes "<ask-id>"`, optional `expires`) and let the human decide. One ask, one proposal, one rule.
- **Invite spot-checks after graduating.** Once a rule runs silently, proactively offer `blood-pact trust --sample` so the human can audit recent allowed actions. Early drift is cheap; late drift is not.
- **Own misses cleanly.** Record `undone`, tighten *just* the broken scope (that rule, that `when` condition, that repo), and keep unrelated autonomy running. Repair the broken rung, not the whole ladder.
- **Coach first-time delegators gently.** If they micromanage harmless reversible checks or abdicate risky actions with zero proof, say it once, in one sentence, and offer the fix (act-and-notify, or a `require` gate). Never nag.

## Essential Authoring Rules (Zero-Hop Cheat Sheet)

**Precedence:** `forbid > require_failed > sticky/ratchet/cp ask > ask > allow > fallback`

### Operators & Syntax Cheat Sheet (Read First)
- **ALL operators are INFIX (`lhs op rhs`), NEVER function calls.** Never write `any_in(a, b)`, `all_in(a, b)`, `not(a == b)` with malformed nesting, or `=` instead of `==`.
- Exact infix examples:
  - `target.recipients all_in sets.team`
  - `target.tables any_in ["orders", "payments"]`
  - `target.branch not in ["main", "prod"]`
  - `not (target.host matches "*.internal")`
  - `target.amount_usd <= 50`
  - `target.env == "prod"` (always `==`, never `=`)
- Boolean/comparison operators: `and`, `or`, `not (...)`, `==`, `!=`, `<`, `<=`, `>`, `>=`, `in`, `not in`, `all_in`, `any_in`, `host_in`, `cidr`, `within`, `matches` (glob `*`/`?`, never regex). **Never** use `&&`, `||`, `!`, `not_in`, or bare `not x matches y`.
- **Autonomy posture keywords:** CLI `init --posture` accepts `guided | check-in | delegated`, **but `.policy` files only accept `autonomy deep-pair` or `autonomy check-in`** (never `guided`, `delegated`, `auto`, `logged`, or `hands-off`; `logged` is a runtime JSON output label only).
- **`set` / `record` placement & pinning:** declare inside a `scope "..." { ... }` block. **Child scopes cannot redefine or shadow an ancestor's `set` or `record` name** (`set_shadowing_ancestor` / `record_shadowing_ancestor` error); they may declare new sets composing parent ones (`set sub_hosts = allowed_hosts + ["extra.example"]`). Default pinned allowlist: **ONLY `global`, `domain:*`, `personal:*`, `pack:*`, and `org:*`** default to pinned; all other scopes (`repo:*`, `local:*`, `project:*`, `team:*`, `workspace:*`, etc.) default to **unpinned** unless passed via `--pinned-scopes`.
- `relaxes "<ask-id>"`: binding `allow` only, pinned scope only. Targets ONE named, non-wildcard, non-`sticky`, relaxable `ask`. **`expires` is optional** (omit = permanent standing unbolt; set `YYYY-MM-DD` = expiring).
- `trial <effect> ... until <YYYY-MM-DD|Nd|Nh>`: non-binding; skips live `check(...)`.
- `allow ... notify`: act-and-notify middle step between `ask` and silent `allow`. The rule stays a binding `allow` (lattice unchanged); each matching run records a `notify` receipt, surfaces in hooked chat (`additionalContext`), and matches `watch --only notify`. In non-hook harnesses (`eval`), `notify: true` is returned in JSON without writing receipts. Syntax: `allow "id" action [when expr] notify because "..." from <scheme>:<id>`.
- Ordered enums: `stage`: `prototype < dev < staging < prod` (unknown→`prod`). `tier`: `unknown < local-small < mid < frontier` (unknown→`unknown`).
- Budgets (UTF-8 value bytes): `fact` ≤ 3,072 B composed; `pref` ≤ 1,024 B single / 3,072 B composed.
- Reserved `fact` keys/prefixes: `stage`, `os`, `arch`, `cap`, `caps`, `sets`, `records`, `repo.*`, `env.*`, `actor.*`, `task.*`, `reviewer.*`, `provenance.*`, `replay_diff.*`, `sets.*`, `records.*`.

### `pact.checks.json` Schema (Place at Repository Root, NOT `~/.config/pact/`)

Before writing `pact.checks.json`, inspect actual repo files (`package.json`, `pyproject.toml`, `Cargo.toml`, `package.blood`, existing test files) so commands match the real toolchain (e.g. don't write `npm test` without `package.json`, or `pytest` with no tests). Add `__pycache__/` to `.gitignore` in Python repos so running checks doesn't leave untracked files and trip the tree-SHA check.

Exact shape: a JSON object mapping check names to **non-empty arrays of strings (argv, no shell)**:
```json
{
  "tests": ["python3", "-m", "unittest"],
  "lint": ["cargo", "clippy", "--all-targets"]
}
```
Never emit objects like `{"argv": [...], "description": "..."}` — each value must be a bare string array.

### Valid `target.*` Fields by Namespace (Authoritative)

Only reference fields listed below for each namespace (other field names trigger `unknown_target_field` lint errors):

| Namespace | Valid `target.*` fields |
|---|---|
| `fs` | `realpath` (str), `relpath` (str), `ext` (str), `exists` (bool), `is_symlink` (bool) |
| `http` | `scheme` (str), `host` (str), `port` (num), `path` (str), `method` (str), `query_keys` (str[]), `is_loopback` (bool), `is_private_ip` (bool) |
| `net` | `proto` (str), `ip` (str), `port` (num), `direction` (str) |
| `ssh` | `user` (str), `host` (str), `port` (num), `command` (str), `has_port_forward` (bool), `has_proxy_cmd` (bool), `options` (record) |
| `shell` | `argv` (str[]), `bin` (str), `subcommand` (str), `cmd` (str), `cwd` (str), `env_keys` (str[]) |
| `git` | `repo` (str), `branch` (str), `remote` (str), `force` (bool), `paths` (str[]) |
| `sql` | `statement` (str), `tables` (str[]), `has_where` (bool), `is_destructive` (bool), `env` (str) |
| `agent` | `child_role` (str), `title` (str), `goal` (str), `prompt_words` (num), `prompt_chars` (num), `trigger` (str), `has_user_ref` (bool), `has_code_block` (bool), `has_regex` (bool), `ref_types` (str[]) |
| `comms` | `channel` (str), `recipients` (str[]), `domains` (str[]), `recipient_count` (num), `is_public` (bool), `has_attachments` (bool), `thread_id` (str) |
| `calendar` | `attendees` (str[]), `domains` (str[]), `attendee_count` (num), `duration_minutes` (num), `is_public` (bool), `start_hour` (num), `end_hour` (num), `calendar_name` (str) |
| `spend` | `amount_usd` (num), `currency` (str), `recurring` (bool), `merchant` (str), `category` (str), `refundable` (bool), `payment_method_change` (bool) |
| `docs` | `path` (str), `folder` (str), `recipients` (str[]), `domains` (str[]), `is_public` (bool), `permission` (str), `sensitivity` (str) |
| `web` | `host` (str), `url` (str), `action_kind` (str), `is_public` (bool), `has_credentials` (bool) |
| `crm` | `object_type` (str), `field_names` (str[]), `amount_usd` (num), `is_public` (bool), `owner` (str) |

Common mistakes to avoid: use `comms` `target.recipients` (not `recipient`/`to`), `calendar` `target.attendees` (not `recipients`), `comms.post` `target.is_public` (not `visibility`/`platform`), and `git.push` `target.force` (not `flags`).

### What `pack:base:core` Already Covers

When your policy uses `inherit "pack:base:core"`, do **not** write broad `allow` rules that collide with these baseline forbids (which triggers `forbid_weakened` warnings — narrow the `allow`'s `when` predicate so it does not overlap the forbid):
- **Forbids:** `secret.write` to policy/git/notes/wiki/ledger; reading/writing/deleting `.env*`, `.ssh/*`, `.aws/*`, `.pem`/`.key`/`.p12`, keychains, browser stores; persistence files (`.bashrc`, `.zshrc`, `authorized_keys`, `crontab` mutations); link-local/metadata SSRF (`169.254.0.0/16`, `fe80::/10`); `curl|sh`, `wget|sh`, `sudo`, `chmod 777`, `--no-verify`, `--dangerously-skip-permissions`, `rm -rf ~`; force-push to `main`/`master`; SSH tunnels/proxy commands; Pact self-protection (`core-self-protect-*`).
- **Sticky asks:** modifying/moving/deleting `pact.checks.json`, `*.policy`, or `packs/*` (`core-ask-control-plane-write|move|delete`).
- **Allows:** in-repo `fs.*` outside `repo.secrets_dir`, local `git` commands (`status`, `diff`, `log`, `show`, `add`, `commit`, `branch`, `checkout`, `switch`, `rev-parse`), safe read-only/test shell commands (`cd`, `ls`, `cat`, `rg`, `grep`, `pytest`, `vitest`, `cargo test/check/clippy`, etc.), loopback and GitHub `GET`.
- **Asks:** `fs.write/move/delete` outside `repo.root` (`core-ask-fs-write-outside`, `core-ask-fs-move-outside`, `core-ask-fs-delete-outside`), `git.push` (`core-ask-git-push`), `env`/`printenv` (`core-ask-shell-env`), PR merges/publishes (`core-ask-publish-merge`), infra applies/deletes (`core-ask-infra-mutate`), package installs (`core-ask-package-install`), outbound HTTP (`core-ask-http-outbound`), `ssh.exec` (`core-ask-ssh-exec`).

**Minimal valid policy:**
```policy
scope "global" {
  autonomy check-in
    from human:onboarding

  sticky ask "confirm-prod-deploy" shell.exec
    when target.cmd matches "*deploy*prod*"
    because "Always confirm production deployments."
    from human:onboarding

  require "tests-before-push" check("tests") for git.push
    because "Run tests before pushing."
    from human:onboarding

  allow "allow-docs-read" docs.read
    because "Reading documents has no side effects."
    from human:onboarding

  fact spend.max_auto_usd = 0
    from human:onboarding
}
```

**Top traps:**
1. Quote rule IDs (`forbid "id" git.push`); never quote `fact`/`pref` keys (`pref a.b = "x"`).
2. Reference facts bare in `when` (`target.amount_usd > spend.max_auto_usd`). Omit `when` instead of `when true`.
3. `require "id" check("name") for git.push` (ID before `check`).
4. Use `not in` / `not (...)`, never `not_in` or `&&`/`||`/`!`. Use `all_in` / `any_in` for lists (empty/missing → `false`; supports `*@domain` and `*.domain` inside `set` membership checks).
5. `matches` is glob (`*`, `?`, `**/`), never regex.
6. Put spaces around `-` in `set` diffs (`a - b`). `set`/`record` require pinned scopes; nested records forbidden.
7. Every rule and `require` needs `because "..."` and `from <scheme>:<id>`.
8. Never leave a `.policy` file empty (`empty_policy`).
9. Use canonical verbs: `comms.send`/`comms.post` (not `reply`), `web.submit`/`web.navigate` (not `click`), `spend.commit`/`spend.refund` (not `charge`).

**Day-2 commands:** `run <check>` / `verify [check]` (executes argv from `pact.checks.json`, stamps tree-SHA evidence in `<state-dir>/evidence.json`) · `attest --kind review|human_approval` / `attest list` (`--state-dir <dir>`) · `watch [--once] [--only allow,ask,forbid,trial,relaxes,notify] [--limit N] [--json]` · `trust outcome <receipt-id> <approved|rejected|undone> [--state-dir <dir>]` · `trust [--board] [--proposals] [--min-reps N] [--scope s] [--json] [--stale] [--stale-days N (30)] [--sample [N] (5)] [--seed <u64>] [--now <iso>]` · `lease grant --task <id> --action <pat> --max-uses <N> [--min-tier <t>]` · `explain <paths...> [--format text|json]` · `init --status|--uninstall`.

Full reference (all 14 namespace schemas, lint codes, CLI flags, exit codes, JSON shapes, hook mapping): [`docs/agent-reference.md`](docs/agent-reference.md).
