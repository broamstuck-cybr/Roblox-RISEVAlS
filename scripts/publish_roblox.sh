#!/usr/bin/env bash
set -euo pipefail

# Official Roblox Open Cloud Places API publisher for RISEVALS
# Uploads risevals.rbxlx after running typecheck, Lune tests, and Rojo build.
# Never logs or prints ROBLOX_API_KEY.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

DRY_RUN=false
SKIP_CHECKS=false
VERSION_TYPE_ARG=""

usage() {
  cat <<'EOF'
Usage: ./scripts/publish_roblox.sh [OPTIONS]

Build, verify, and publish RISEVALS to Roblox via Open Cloud Places API.

Options:
  --dry-run                Validate checks, .gitignore hygiene, place file, and target URL without uploading.
  --skip-checks            Skip npm run typecheck / test / build (use existing risevals.rbxlx).
  --version-type <TYPE>    Roblox versionType: Published (default) or Saved.
  -h, --help               Show this help message.

Environment variables (loaded from environment or local gitignored .env):
  ROBLOX_UNIVERSE_ID       Numeric Experience/Universe ID from create.roblox.com
  ROBLOX_PLACE_ID          Numeric Start Place ID from create.roblox.com
  ROBLOX_API_KEY           Open Cloud API Key with universe-places:write permission
  ROBLOX_VERSION_TYPE      Optional default for versionType (Published | Saved)
  RISEVALS_PLACE_FILE      Optional relative path to place file (default: risevals.rbxlx)
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    --skip-checks)
      SKIP_CHECKS=true
      shift
      ;;
    --version-type)
      if [[ $# -lt 2 ]]; then
        echo "ERROR: --version-type requires an argument (Published or Saved)." >&2
        exit 1
      fi
      VERSION_TYPE_ARG="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "ERROR: Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

cd "${ROOT_DIR}"

# Ensure .env is ignored by git before touching secrets
if command -v git >/dev/null 2>&1 && [[ -d "${ROOT_DIR}/.git" ]]; then
  if ! git check-ignore -q .env; then
    echo "ERROR: .env is NOT ignored by .gitignore. Refusing to continue." >&2
    exit 1
  fi
fi

# Safely parse allowlisted keys from local .env without arbitrary shell evaluation
load_env_file() {
  local env_file="$1"
  [[ -f "${env_file}" ]] || return 0
  local line key val
  while IFS= read -r line || [[ -n "${line}" ]]; do
    line="${line%$'\r'}"
    [[ -z "${line}" || "${line}" =~ ^[[:space:]]*# ]] && continue
    if [[ "${line}" =~ ^[[:space:]]*([A-Z0-9_]+)=(.*)$ ]]; then
      key="${BASH_REMATCH[1]}"
      val="${BASH_REMATCH[2]}"
      # Strip matching surrounding quotes
      if [[ "${val}" =~ ^\"(.*)\"$ ]]; then
        val="${BASH_REMATCH[1]}"
      elif [[ "${val}" =~ ^\'(.*)\'$ ]]; then
        val="${BASH_REMATCH[1]}"
      fi
      case "${key}" in
        ROBLOX_UNIVERSE_ID|ROBLOX_PLACE_ID|ROBLOX_API_KEY|ROBLOX_VERSION_TYPE|RISEVALS_PLACE_FILE)
          if [[ -z "${!key:-}" ]]; then
            printf -v "${key}" '%s' "${val}"
          fi
          ;;
      esac
    fi
  done < "${env_file}"
}

load_env_file "${ROOT_DIR}/.env"

VERSION_TYPE="${VERSION_TYPE_ARG:-${ROBLOX_VERSION_TYPE:-Published}}"
PLACE_FILE="${RISEVALS_PLACE_FILE:-risevals.rbxlx}"
UNIVERSE_ID="${ROBLOX_UNIVERSE_ID:-0}"
PLACE_ID="${ROBLOX_PLACE_ID:-0}"
API_KEY="${ROBLOX_API_KEY:-}"

if [[ "${VERSION_TYPE}" != "Published" && "${VERSION_TYPE}" != "Saved" ]]; then
  echo "ERROR: Invalid ROBLOX_VERSION_TYPE '${VERSION_TYPE}'. Must be 'Published' or 'Saved'." >&2
  exit 1
fi

if [[ "${PLACE_FILE}" == /* || "${PLACE_FILE}" == *".."* ]]; then
  echo "ERROR: RISEVALS_PLACE_FILE must be a relative path inside the repository." >&2
  exit 1
fi

if [[ ! -f "${ROOT_DIR}/.env.example" ]]; then
  echo "ERROR: Missing .env.example template in repository root." >&2
  exit 1
fi

if [[ "${SKIP_CHECKS}" == "false" ]]; then
  echo "[1/3] Running pre-publish verification (typecheck, test, build)..."
  npm run typecheck
  npm test
  npm run build
else
  echo "[1/3] Skipping npm checks (--skip-checks enabled)."
fi

if [[ ! -f "${ROOT_DIR}/${PLACE_FILE}" ]]; then
  echo "ERROR: Place file '${PLACE_FILE}' not found. Run 'npm run build' first." >&2
  exit 1
fi

case "${PLACE_FILE}" in
  *.rbxlx)
    CONTENT_TYPE="application/xml"
    ;;
  *.rbxl)
    CONTENT_TYPE="application/octet-stream"
    ;;
  *)
    echo "ERROR: Unsupported place file extension for '${PLACE_FILE}' (expected .rbxlx or .rbxl)." >&2
    exit 1
    ;;
esac

PLACE_BYTES="$(wc -c < "${ROOT_DIR}/${PLACE_FILE}" | tr -d '[:space:]')"
ENDPOINT="https://apis.roblox.com/universes/v1/${UNIVERSE_ID}/places/${PLACE_ID}/versions?versionType=${VERSION_TYPE}"

if [[ "${DRY_RUN}" == "true" ]]; then
  echo "[2/3] Dry-run validation:"
  echo "  - .env gitignore guard : OK"
  echo "  - .env.example present : OK"
  echo "  - Place file           : ${PLACE_FILE} (${PLACE_BYTES} bytes, ${CONTENT_TYPE})"
  echo "  - Target endpoint      : ${ENDPOINT}"
  if [[ "${UNIVERSE_ID}" =~ ^[1-9][0-9]*$ && "${PLACE_ID}" =~ ^[1-9][0-9]*$ ]]; then
    echo "  - Universe/Place IDs   : Configured"
  else
    echo "  - Universe/Place IDs   : Placeholder/unset (fill .env before live publish)"
  fi
  if [[ -n "${API_KEY}" ]]; then
    echo "  - ROBLOX_API_KEY       : Set (redacted)"
  else
    echo "  - ROBLOX_API_KEY       : Not set (fill .env before live publish)"
  fi
  echo "[3/3] Dry-run complete. No HTTP request was sent."
  exit 0
fi

# Live publish validation
if [[ ! "${UNIVERSE_ID}" =~ ^[1-9][0-9]*$ ]]; then
  echo "ERROR: ROBLOX_UNIVERSE_ID must be a positive integer (set in .env or environment)." >&2
  exit 1
fi
if [[ ! "${PLACE_ID}" =~ ^[1-9][0-9]*$ ]]; then
  echo "ERROR: ROBLOX_PLACE_ID must be a positive integer (set in .env or environment)." >&2
  exit 1
fi
if [[ -z "${API_KEY}" ]]; then
  echo "ERROR: ROBLOX_API_KEY is empty. Create a scoped Open Cloud key and set it in .env." >&2
  exit 1
fi

if ! command -v curl >/dev/null 2>&1; then
  echo "ERROR: curl is required for Open Cloud publishing." >&2
  exit 1
fi

echo "[2/3] Uploading ${PLACE_FILE} (${PLACE_BYTES} bytes) to Roblox Open Cloud (${VERSION_TYPE})..."

RESP_BODY_FILE="$(mktemp)"
trap 'rm -f "${RESP_BODY_FILE}"' EXIT

# Pass x-api-key via curl stdin config so the secret never appears in process arguments
HTTP_STATUS="$(
  curl --silent --show-error \
    --output "${RESP_BODY_FILE}" \
    --write-out "%{http_code}" \
    --request POST \
    --header "Content-Type: ${CONTENT_TYPE}" \
    --data-binary "@${ROOT_DIR}/${PLACE_FILE}" \
    --config - \
    "${ENDPOINT}" <<EOF
header = "x-api-key: ${API_KEY}"
EOF
)"

if [[ "${HTTP_STATUS}" -lt 200 || "${HTTP_STATUS}" -ge 300 ]]; then
  echo "ERROR: Roblox Open Cloud publish failed with HTTP ${HTTP_STATUS}." >&2
  cat "${RESP_BODY_FILE}" >&2
  echo "" >&2
  exit 1
fi

echo "[3/3] Publish succeeded (HTTP ${HTTP_STATUS}):"
cat "${RESP_BODY_FILE}"
echo ""
