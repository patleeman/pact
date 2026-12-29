# Pact v1 Shared Cross-Engine Conformance Suite

Portable fixture suite covering all 12 canonical cross-engine conformance scenarios (`01`, `02a`, `02b`, `03`–`11`) for Pact v1 engines such as Blood Pact (`blood-pact`).

## Layout

- `fixtures.json` — Declarative JSON suite containing 12 scenarios across five fixture kinds:
  - `"eval"` — Policy source + registries + optional leases/attestations + action input -> expected decision (`effect`, `allowExecution`, `stage`, `actorTier`, `relaxedAskIds`, `trialVerdicts`, `leaseUsed`, `leaseRemainingUses`, `segments`, `errorCode`).
  - `"lint"` — Policy source + `pinnedScopes` + `nowIso` -> expected lint pass/fail and required diagnostic `code`s.
  - `"replay"` — Base policy + proposed policy + receipts (empty or populated) -> expected `indeterminate`, `blockedByForbidIncrease`, and `relaxedDeltas`.
  - `"concurrent_lease"` — Lease grant + concurrent final-use attempts + idempotent retry + pre-dispatch cancel/release -> expected single winner, idempotent receipt match, and recovered reservation.
  - `"relaxes_suite"` — Standing `allow ... relaxes "<ask-id>"` checks (pinned vs unpinned, optional `expires`, `sticky ask`, ratchet/control-plane exclusion, and secondary unrelaxed `ask`s).

## Running

```sh
blood-pact conformance conformance/v1/fixtures.json
```
