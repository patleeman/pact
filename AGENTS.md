# AGENTS.md — Blood Pact

Repository contract for coding agents contributing to `blood-pact` (standalone native Blood `v0.0.25+` implementation of Pact v1).

## Layout

- `src/` — Blood source: engine (`value`, `ast`, `lexer`, `parser`, `parser_expr`, `matchers`, `normalizers` + per-domain normalizers, `compiler`, `evaluator`, `evaluator_expr`, `linter`, `linter_checks`, `checks`, `explain`, `context`, `replay`, `trust`, `store`, `secret_scan`, `conformance`, `init`, `init_templates`, `watch`, `lattice_verify`, `main`), CLI (`cli_common`, `cli_runtime`, `cli_evidence`, `cli_help`, `cli_hook`, `cli_policy`), and `*_tests.blood`.
- `packs/` — 27 tested starter packs (`base/`, `delegation/`, `domains/`, `roles/`, `everyday/`) + 1 overlay template (`overlays/local.example.policy`), indexed in `packs/catalog.yaml`.
- `conformance/v1/` — canonical Pact v1 conformance suite (`fixtures.json`, 12 scenarios).
- `docs/` — human guides (`why-blood-pact.md`, `quickstart.md`, `language-and-packs.md`, `trust-and-unbolting.md`, `formal-verification.md`) + dense agent spec (`agent-reference.md`).
- `SKILL.md` — website-linked agent onboarding & authoring runbook.
- `llms.txt` — tight agent routing index.
- `install.sh` — portable POSIX installer (`--dry-run`, `--bin-dir`, `--install-skill`, `--skill-dir`, `--help`).
- `package.blood` — package manifest (`test_deps: verify`).

## Build & Verify

```sh
blood --db .blood-db check
blood --db .blood-db test
blood --db .blood-db build -o blood-pact
./blood-pact check packs/
./blood-pact test packs/
./blood-pact conformance conformance/v1/fixtures.json
sh -n install.sh && ./install.sh --dry-run
```

Keep `.blood-db/` at mode `0700` (gitignored). Do not commit compiled binaries (`blood-pact`, `target/`).

## Hard Invariants

- **Human vs agent doc split:** keep `README.md` and human `docs/*.md` in plain Simple English without flag matrices or DSL trivia; keep technical specs dense in `SKILL.md`, `docs/agent-reference.md`, and `AGENTS.md`.
- **Lattice:** `forbid > require_failed > sticky/ratchet/cp ask > ask > allow > fallback`. Never let `trial`, plain `allow`, `ask`, or leases bypass `forbid` or unmet `require`.
- **`relaxes`:** binding `allow` in pinned scope only; targets one named, non-wildcard, non-`sticky`, relaxable `ask` ID; `expires` is optional.
- **No reserved fact overrides or personal leaks:** zero personal paths, hostnames, real internal IDs, or secrets in tracked files.
- **Effects & proof:** keep core logic mockable via `needs { std.sys.Fs }` / `provide { std.sys.MemFs }`; update `src/lattice_verify.blood` and `verify.breaks` mutants whenever changing lattice transitions.
- **Self-contained:** never depend on external sibling repos for `packs/` or `conformance/`.
- **Packs:** run `./blood-pact check packs/` (0 errors, 0 warnings) and `./blood-pact test packs/` (362/362) after any pack edit.
