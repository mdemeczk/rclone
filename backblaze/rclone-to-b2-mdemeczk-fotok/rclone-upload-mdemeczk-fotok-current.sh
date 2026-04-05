#!/bin/bash
set -euo pipefail

# Backblaze B2 upload script using rclone
# Uploads a local folder to:
#   b2fotok:mdemeczk-fotok/current
#
# Behavior:
# - preserves folder structure
# - copies all files from the source folder
# - does NOT delete files from the remote side
# - supports run and dry-run modes
#
# Usage:
#   ./rclone-upload-mdemeczk-fotok-current.sh /path/to/source dry-run
#   ./rclone-upload-mdemeczk-fotok-current.sh /path/to/source run

# ===== CONFIG =====
RCLONE_REMOTE="b2fotok"
BUCKET_NAME="mdemeczk-fotok"
DEST_PATH="current"

# ===== INPUTS =====
SOURCE_DIR="${1:-}"
MODE="${2:-run}"   # allowed values: run | dry-run

# ===== LOG =====
TIMESTAMP="$(date +%F-%H%M%S)"
LOG_FILE="${HOME}/b2-fotok-upload-${TIMESTAMP}.log"

# ===== VALIDATION =====
if [[ -z "${SOURCE_DIR}" ]]; then
  echo "Usage: $0 /path/to/local/folder [run|dry-run]"
  exit 1
fi

if [[ ! -d "${SOURCE_DIR}" ]]; then
  echo "Error: Source directory does not exist: ${SOURCE_DIR}"
  exit 1
fi

if ! command -v rclone >/dev/null 2>&1; then
  echo "Error: rclone is not installed or not in PATH"
  exit 1
fi

if [[ "${MODE}" != "run" && "${MODE}" != "dry-run" ]]; then
  echo "Error: Mode must be 'run' or 'dry-run'"
  exit 1
fi

# ===== INFO =====
echo "Starting upload..."
echo "Source: ${SOURCE_DIR}"
echo "Destination: ${RCLONE_REMOTE}:${BUCKET_NAME}/${DEST_PATH}"
echo "Mode: ${MODE}"
echo "Log file: ${LOG_FILE}"

# ===== COMMON RCLONE ARGUMENTS =====
COMMON_ARGS=(
  copy
  "${SOURCE_DIR}"
  "${RCLONE_REMOTE}:${BUCKET_NAME}/${DEST_PATH}"
  --create-empty-src-dirs
  --progress
  --transfers 4
  --checkers 8
  --fast-list
  --log-file="${LOG_FILE}"
  --log-level INFO
)

# ===== EXECUTION =====
if [[ "${MODE}" == "dry-run" ]]; then
  rclone "${COMMON_ARGS[@]}" --dry-run
else
  rclone "${COMMON_ARGS[@]}"
fi

echo "Upload finished successfully."
echo "Saved log: ${LOG_FILE}"