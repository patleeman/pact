# How to Delegate

You are probably a strong individual contributor who has never managed anyone. Handing work to an AI agent feels risky for the same reason: you cannot see what it will do, or when. Pact turns that guesswork into a ladder you climb one rung at a time.

This guide takes five minutes. It covers the four stages of delegation, how to tell delegating from abdication, and how to recover when something goes wrong.

## The Four Stages

Run `blood-pact trust --board` to see which stage each active scope sits in. Move rules up one stage at a time, and never skip a stage.

### Stage 1: Floor (Permissions)

Draw the lines you will never cross. Write down two or three actions an agent must never take without asking you. Common picks: production deploys, moving money, sending external messages, deleting data.

Encode each line as a `forbid` (never runs) or a `sticky ask` (always asks, no matter how clean the reps are). Floor rules never graduate. They are the floor, not a starting point.

```policy
scope "global" {
  forbid "no-force-push" git.push
    when target.force == true
    because "Force pushes rewrite shared history."
    from human:you

  sticky ask "confirm-prod-deploy" shell.exec
    when target.cmd matches "*deploy*prod*"
    because "Production deploys always wait for your yes."
    from human:you
}
```

### Stage 2: Coaching (Standards & Proof)

Teach the agent what "good" looks like. Write your standards down as `pref` and `fact` rules, and require proof before consequential actions.

Proof climbs a ladder. First come deterministic checks: real commands from your repo's `pact.checks.json`, like tests or linters. Then a quick spot-check from a cheap local model. Then a full review from a frontier model. Climb only when the cheaper rung is not enough.

```policy
scope "global" {
  require "tests-before-push" check("project-tests") for git.push
    because "Run the project tests before any push."
    from human:you
}
```

### Stage 3: Earned Delegation

Move reversible work up smoothly. A rule that keeps earning clean approvals can become act-and-notify: the agent acts on its own, and you get a short note each time.

```policy
scope "global" {
  allow "notify-private-doc-shares" docs.share
    when target.is_public == false
    notify because "Private shares run on their own, but you hear about each one."
    from human:you
}
```

Skim the notes with `blood-pact watch --only notify`. When they stay clean for a few weeks, drop `notify` and let the rule run silently. Keep spot-checking a few times a month with `blood-pact trust --sample`.

### Stage 4: Full Ownership & Moving On

Some scopes are clean and boring. Stop watching them and move your attention to the next problem.

Full ownership does not mean never looking again. It means looking only when something changes: a new rule, a new model, or a miss. The board tells you where to spend attention.

## Delegating vs. Abdicating

Delegation hands over work with a floor underneath and proof on top. Abdication hands over work with neither. Two failure modes to watch for:

- **Micromanagement** — asking permission for harmless, reversible things. You become the bottleneck, and the agent learns nothing. Fix it by letting reversible checks run and notify.
- **Abdication** — a broad `allow` on a risky action with zero proof. You find out about problems after they happen. Fix it by adding a `require` gate or dropping the rule back to `ask`.

Quick test: if you would be surprised by the outcome, the rule is too loose. If you are checking things that cannot hurt you, the rule is too tight.

## Reversible vs. Irreversible Doors

Before writing a rule, ask one question: **if this goes wrong, can we undo it?**

- **Irreversible** — money sent, production broken, message delivered. Give it a hard floor: `forbid` or `sticky ask`. No exceptions, no graduation.
- **Reversible with effort** — a push to a shared repo, a big refactor. Give it a proof gate: `require` a check or a review before the action runs.
- **Reversible and cheap** — drafts, local edits, reads. Give it act-and-notify: `allow ... notify`, then silent `allow` after clean reps.

The door decides the rule, not the verb. The same verb can sit on two rungs: drafting an email is reversible, sending it is not.

## Recovering Cleanly From a Miss

When an allowed action goes wrong, do not tear down the ladder. Repair the broken rung.

1. Record the miss as `undone` so the receipt store and the ratchet see it.
2. Tighten only the broken scope: drop that one rule back to `ask`, add a `require` gate, or narrow its condition.
3. Leave unrelated autonomy running. A miss in docs says nothing about spends.

The undo ratchet pulls trust back automatically and blocks new unbolt proposals until things are clean again. That is the system protecting you, not punishing you.

## Knowing When to Stop Watching

You do not need to watch everything. Use the tools to decide where to look:

- `blood-pact trust --board` — see which stage each active scope sits in. Spend attention on the lowest, riskiest rung.
- `blood-pact trust --sample` — spot-check a handful of recent allowed actions. Run it after any rule graduates.
- `blood-pact trust --stale` — find rules that drifted out of use, and high-stakes allows with no proof gate.
- `blood-pact watch --only notify` — skim only act-and-notify events, without the full stream.

A good week looks like: skim the notifications for two minutes, run one sample, and move on. If the board is clean, your attention belongs somewhere else.

---

Next: [Trust & Unbolting](trust-and-unbolting.md) for the mechanics, or [Quickstart](quickstart.md) if you have not set up yet.