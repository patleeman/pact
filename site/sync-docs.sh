#!/bin/sh
# Sync public Markdown guides and agent entrypoints into site/
# so site/ can be served standalone (e.g. `python3 -m http.server -d site`).
set -eu

REPO_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
SITE_DIR="$REPO_ROOT/site"

mkdir -p "$SITE_DIR/docs"

cp "$REPO_ROOT/SKILL.md" "$SITE_DIR/SKILL.md"
cp "$REPO_ROOT/llms.txt" "$SITE_DIR/llms.txt"

for doc in \
  why-blood-pact.md \
  quickstart.md \
  how-to-delegate.md \
  language-and-packs.md \
  trust-and-unbolting.md \
  formal-verification.md \
  agent-reference.md
do
  cp "$REPO_ROOT/docs/$doc" "$SITE_DIR/docs/$doc"
done

printf 'Synced SKILL.md, llms.txt, and 7 docs into %s\n' "$SITE_DIR"
