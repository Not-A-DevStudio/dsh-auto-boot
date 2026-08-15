#!/usr/bin/env bash
set -euo pipefail

NVM_DIR="${DSH_NVM_DIR:-$HOME/.nvm}"
if [ -s "$NVM_DIR/nvm.sh" ]; then
  set +e
  . "$NVM_DIR/nvm.sh"
  nvm use default >/dev/null 2>&1
  set -e
fi

if [ "$(id -u)" -eq 0 ]; then
  echo "WARNING: running as root; use a dedicated non-root user (see README)." >&2
fi

MODE="--npx"
HARNESS_DIR=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    --web)
      MODE="--web"
      shift
      ;;
    --npx)
      MODE="--npx"
      shift
      ;;
    --path)
      HARNESS_DIR="$2"
      shift 2
      ;;
    -h|--help)
      echo "Usage: $0 [--web|--npx] [--path <absolute-harness-dir>]"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if [ "$MODE" = "--web" ]; then
  if [ -z "$HARNESS_DIR" ]; then
    echo "ERROR: --web requires --path <absolute-harness-dir>" >&2
    exit 1
  fi
  case "$HARNESS_DIR" in
    /*) ;;
    *)
      echo "ERROR: --path must be an absolute path: $HARNESS_DIR" >&2
      exit 1
      ;;
  esac
  if [ ! -d "$HARNESS_DIR" ]; then
    echo "ERROR: harness directory not found: $HARNESS_DIR" >&2
    exit 1
  fi
  if [ ! -O "$HARNESS_DIR" ]; then
    echo "ERROR: harness directory not owned by service user: $HARNESS_DIR" >&2
    exit 1
  fi
  mode="$(stat -c '%a' "$HARNESS_DIR" 2>/dev/null || true)"
  grp_oth="${mode#${mode%??}}"
  case "$grp_oth" in
    *2*|*3*|*6*|*7*)
      echo "ERROR: harness directory must not be writable by group/others: $HARNESS_DIR (mode $mode)" >&2
      exit 1
      ;;
  esac
  cd "$HARNESS_DIR"
  exec pnpm dsh web
fi

exec npx --yes @deepseek-ai/dsh web
