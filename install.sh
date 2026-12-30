#!/bin/sh
set -eu

# Install blood-pact binary, optional pact symlink, and optional SKILL.md for local agents.
# Usage: ./install.sh [--bin-dir <dir>] [--no-pact-alias] [--install-skill] [--skill-dir <dir>] [--dry-run] [--help]

BIN_DIR="${BLOOD_PACT_BIN_DIR:-${HOME}/.local/bin}"
SKILL_DIR="${BLOOD_PACT_SKILL_DIR:-${HOME}/.agents/skills/blood-pact}"
INSTALL_SKILL=0
INSTALL_PACT_ALIAS=1
DRY_RUN=0

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Install the blood-pact CLI binary from this repository (using the Blood
compiler) and optionally copy SKILL.md into a local agent skills directory.

Options:
  --bin-dir <dir>     Install directory for blood-pact (default: ~/.local/bin)
  --no-pact-alias     Do not create a pact -> blood-pact symlink in --bin-dir
  --install-skill     Install SKILL.md and linked docs (llms.txt, docs/agent-reference.md) into ~/.agents/skills/blood-pact/
  --skill-dir <dir>   Target directory for the skill bundle (implies --install-skill)
  --dry-run           Print planned actions without writing any files
  -h, --help          Show this help text
EOF
}

die() {
  printf 'error: %s\n' "$1" >&2
  exit 1
}

run_or_echo() {
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '[dry-run] %s\n' "$*"
  else
    "$@"
  fi
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --bin-dir)
      [ "$#" -ge 2 ] || die "--bin-dir requires a directory argument"
      BIN_DIR="$2"
      shift 2
      ;;
    --bin-dir=*)
      BIN_DIR="${1#*=}"
      shift
      ;;
    --no-pact-alias)
      INSTALL_PACT_ALIAS=0
      shift
      ;;
    --install-skill)
      INSTALL_SKILL=1
      shift
      ;;
    --skill-dir)
      [ "$#" -ge 2 ] || die "--skill-dir requires a directory argument"
      SKILL_DIR="$2"
      INSTALL_SKILL=1
      shift 2
      ;;
    --skill-dir=*)
      SKILL_DIR="${1#*=}"
      INSTALL_SKILL=1
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "unknown option: $1 (run with --help)"
      ;;
  esac
done

[ -n "$BIN_DIR" ] || die "--bin-dir cannot be empty"
if [ "$INSTALL_SKILL" -eq 1 ]; then
  [ -n "$SKILL_DIR" ] || die "--skill-dir cannot be empty"
fi

DEST_BIN="${BIN_DIR%/}/blood-pact"
DEST_ALIAS="${BIN_DIR%/}/pact"
ALIAS_INSTALLED=0
HAS_SOURCE=0
if [ -f "${SCRIPT_DIR}/package.blood" ] && [ -f "${SCRIPT_DIR}/src/main.blood" ]; then
  HAS_SOURCE=1
fi

printf 'blood-pact installer\n'
printf '  bin target: %s\n' "$DEST_BIN"
if [ "$INSTALL_SKILL" -eq 1 ]; then
  printf '  skill target: %s/ (SKILL.md, llms.txt, docs/agent-reference.md)\n' "${SKILL_DIR%/}"
fi
if [ "$DRY_RUN" -eq 1 ]; then
  printf '  mode: dry-run (no files will be changed)\n'
fi

if [ "$HAS_SOURCE" -eq 1 ]; then
  if command -v blood >/dev/null 2>&1; then
    BLOOD_VER="$(blood --version 2>/dev/null || printf 'unknown')"
    printf '  toolchain: %s\n' "$BLOOD_VER"

    if [ "$DRY_RUN" -eq 1 ]; then
      printf '[dry-run] build %s/src/main.blood -> <temp>/blood-pact using blood --db <temp>/db build\n' "$SCRIPT_DIR"
      printf '[dry-run] mkdir -p %s\n' "$BIN_DIR"
      printf '[dry-run] install -m 0755 <temp>/blood-pact %s\n' "$DEST_BIN"
      if [ "$INSTALL_PACT_ALIAS" -eq 1 ]; then
        if [ ! -e "$DEST_ALIAS" ] && [ ! -L "$DEST_ALIAS" ]; then
          printf '[dry-run] ln -s blood-pact %s\n' "$DEST_ALIAS"
        elif [ -L "$DEST_ALIAS" ]; then
          ALIAS_TARGET="$(readlink "$DEST_ALIAS" || true)"
          if [ "$ALIAS_TARGET" = "blood-pact" ] || [ "$ALIAS_TARGET" = "$DEST_BIN" ]; then
            printf '[dry-run] ln -sf blood-pact %s\n' "$DEST_ALIAS"
          else
            printf '[dry-run] note: %s already links to %s; leaving it untouched\n' "$DEST_ALIAS" "$ALIAS_TARGET"
          fi
        else
          printf '[dry-run] note: %s already exists and is not a symlink to blood-pact; leaving it untouched\n' "$DEST_ALIAS"
        fi
      fi
    else
      WORK_TMP="$(mktemp -d "${TMPDIR:-/tmp}/blood-pact-install.XXXXXX")"
      trap 'rm -rf "$WORK_TMP"' EXIT HUP INT TERM
      TMP_DB="${WORK_TMP}/blood-db"
      TMP_BIN="${WORK_TMP}/blood-pact"
      mkdir -m 0700 "$TMP_DB"
      (
        cd "$SCRIPT_DIR"
        blood --db "$TMP_DB" build -o "$TMP_BIN"
      )
      mkdir -p "$BIN_DIR"
      install -m 0755 "$TMP_BIN" "$DEST_BIN"
      printf 'installed: %s\n' "$DEST_BIN"
      if [ "$INSTALL_PACT_ALIAS" -eq 1 ]; then
        if [ ! -e "$DEST_ALIAS" ] && [ ! -L "$DEST_ALIAS" ]; then
          ln -s blood-pact "$DEST_ALIAS"
          ALIAS_INSTALLED=1
          printf 'linked: %s -> blood-pact\n' "$DEST_ALIAS"
        elif [ -L "$DEST_ALIAS" ]; then
          ALIAS_TARGET="$(readlink "$DEST_ALIAS" || true)"
          if [ "$ALIAS_TARGET" = "blood-pact" ] || [ "$ALIAS_TARGET" = "$DEST_BIN" ]; then
            ln -sf blood-pact "$DEST_ALIAS"
            ALIAS_INSTALLED=1
            printf 'linked: %s -> blood-pact\n' "$DEST_ALIAS"
          else
            printf 'note: %s already links to %s; leaving it untouched\n' "$DEST_ALIAS" "$ALIAS_TARGET"
          fi
        else
          printf 'note: %s already exists and is not a symlink to blood-pact; leaving it untouched\n' "$DEST_ALIAS"
        fi
      fi
    fi
  else
    if [ "$DRY_RUN" -eq 1 ]; then
      printf '[dry-run] note: blood compiler not found on PATH; would require Blood v0.0.25+ or a prebuilt release binary.\n'
    else
      cat >&2 <<'EOF'
error: blood compiler not found on PATH.

To build from source, install Blood v0.0.25+ and re-run ./install.sh.
Alternatively, download a prebuilt blood-pact binary from
https://github.com/patleeman/pact/releases and place it at
~/.local/bin/blood-pact (chmod +x).
EOF
      exit 1
    fi
  fi
else
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '[dry-run] note: source files not found next to install.sh; would require cloning the repository or downloading a release binary.\n'
  else
    cat >&2 <<'EOF'
error: blood-pact source files (package.blood, src/main.blood) not found next to install.sh.

Clone https://github.com/patleeman/pact.git and run ./install.sh from inside
it, or download a prebuilt binary from https://github.com/patleeman/pact/releases.
EOF
    exit 1
  fi
fi

if [ "$INSTALL_SKILL" -eq 1 ]; then
  SRC_SKILL="${SCRIPT_DIR}/SKILL.md"
  SRC_LLMS="${SCRIPT_DIR}/llms.txt"
  SRC_REF="${SCRIPT_DIR}/docs/agent-reference.md"
  SKILL_BASE="${SKILL_DIR%/}"
  DEST_SKILL="${SKILL_BASE}/SKILL.md"
  DEST_LLMS="${SKILL_BASE}/llms.txt"
  DEST_DOCS="${SKILL_BASE}/docs"
  DEST_REF="${DEST_DOCS}/agent-reference.md"
  if [ ! -f "$SRC_SKILL" ] || [ ! -f "$SRC_LLMS" ] || [ ! -f "$SRC_REF" ]; then
    if [ "$DRY_RUN" -eq 1 ]; then
      printf '[dry-run] note: one or more skill bundle files missing (SKILL.md, llms.txt, docs/agent-reference.md)\n'
    else
      [ -f "$SRC_SKILL" ] || die "SKILL.md not found at ${SRC_SKILL}"
      [ -f "$SRC_LLMS" ] || die "llms.txt not found at ${SRC_LLMS}"
      [ -f "$SRC_REF" ] || die "docs/agent-reference.md not found at ${SRC_REF}"
    fi
  else
    run_or_echo mkdir -p "$SKILL_BASE" "$DEST_DOCS"
    run_or_echo install -m 0644 "$SRC_SKILL" "$DEST_SKILL"
    run_or_echo install -m 0644 "$SRC_LLMS" "$DEST_LLMS"
    run_or_echo install -m 0644 "$SRC_REF" "$DEST_REF"
    if [ "$DRY_RUN" -eq 0 ]; then
      printf 'installed: %s\n' "$DEST_SKILL"
      printf 'installed: %s\n' "$DEST_LLMS"
      printf 'installed: %s\n' "$DEST_REF"
    fi
  fi
fi

case ":${PATH:-}:" in
  *":${BIN_DIR%/}:"*) ;;
  *)
    printf '\nnote: %s is not on your PATH. Add this to your shell profile:\n' "$BIN_DIR"
    printf '  export PATH="%s:$PATH"\n' "$BIN_DIR"
    ;;
esac

if [ "$DRY_RUN" -eq 0 ]; then
  NEXT_CMD="blood-pact"
  if [ "$ALIAS_INSTALLED" -eq 1 ]; then
    NEXT_CMD="pact"
  fi
  printf '\nNext step: hand SKILL.md to your coding or personal agent, or run:\n'
  printf '  %s init --dry-run\n' "$NEXT_CMD"
fi
