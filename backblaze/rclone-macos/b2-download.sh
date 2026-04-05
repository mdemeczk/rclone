#!/bin/sh
set -eu

REMOTE="${REMOTE:-backblaze}"
BUCKET_NAME="${BUCKET_NAME:-truenas-backup-mdemeczky}"
BUCKET="${REMOTE}:${BUCKET_NAME}"

CUR="${BUCKET}/current"
ARC="${BUCKET}/Archive"
DEL="${BUCKET}/deleted"

TMP="/tmp/b2-download-items.txt"
PICKED=""

say() { printf "%s\n" "$*"; }

pick_subfolder() {
  base="$1"
  label="$2"
  PICKED=""

  : > "$TMP" || true
  rclone lsf "$base" --dirs-only --max-depth 1 2>/dev/null | sed 's:/$::' > "$TMP" || true

  if [ ! -s "$TMP" ]; then
    say
    say "No subfolders found under ${label}/"
    return 1
  fi

  say
  say "Subfolders under ${label}/:"
  say "----------------------------"
  nl -w2 -s') ' "$TMP"
  say

  while :; do
    printf "Choose a NUMBER (or 'q' to quit): "
    read -r ans

    case "$ans" in
      q|Q) return 1 ;;
    esac

    case "$ans" in
      *[!0-9]*|'') say "Please enter a number."; continue ;;
    esac

    sel="$(sed -n "${ans}p" "$TMP" | tr -d '\r')"
    if [ -z "${sel:-}" ]; then
      say "Invalid selection."
      continue
    fi

    PICKED="$sel"
    return 0
  done
}

pick_item() {
  base="$1"
  label="$2"
  PICKED=""

  : > "$TMP" || true
  rclone lsf "$base" --max-depth 1 2>/dev/null > "$TMP" || true

  if [ ! -s "$TMP" ]; then
    say
    say "No items found under ${label}/"
    return 1
  fi

  say
  say "Items under ${label}/:"
  say "---------------------"
  nl -w2 -s') ' "$TMP"
  say

  while :; do
    printf "Choose a NUMBER to download (or 'q' to quit): "
    read -r ans

    case "$ans" in
      q|Q) return 1 ;;
    esac

    case "$ans" in
      *[!0-9]*|'') say "Please enter a number."; continue ;;
    esac

    sel="$(sed -n "${ans}p" "$TMP" | tr -d '\r')"
    if [ -z "${sel:-}" ]; then
      say "Invalid selection."
      continue
    fi

    PICKED="$sel"
    return 0
  done
}

download_item() {
  remote_path="$1"
  local_dest="$2"

  say "Downloading ${remote_path} to ${local_dest}..."
  rclone copy "$remote_path" "$local_dest" --progress
  say "Download complete."
}

main_menu() {
  while :; do
    say
    say "=== B2 DOWNLOAD MENU (${BUCKET_NAME}) ==="
    say "1) current (pick item to download)"
    say "2) Archive (pick subfolder, then item to download)"
    say "3) deleted (pick subfolder, then item to download)"
    say "q) quit"
    say
    printf "Select: "
    read -r choice

    case "$choice" in
      1)
        if pick_item "$CUR" "current"; then
          printf "Enter local destination directory (default: ./downloads): "
          read -r dest
          dest="${dest:-./downloads}"
          mkdir -p "$dest"
          download_item "$CUR/$PICKED" "$dest"
        fi
        ;;
      2)
        if pick_subfolder "$ARC" "Archive"; then
          subfolder="$PICKED"
          if pick_item "$ARC/$subfolder" "Archive/$subfolder"; then
            printf "Enter local destination directory (default: ./downloads): "
            read -r dest
            dest="${dest:-./downloads}"
            mkdir -p "$dest"
            download_item "$ARC/$subfolder/$PICKED" "$dest"
          fi
        fi
        ;;
      3)
        if pick_subfolder "$DEL" "deleted"; then
          subfolder="$PICKED"
          if pick_item "$DEL/$subfolder" "deleted/$subfolder"; then
            printf "Enter local destination directory (default: ./downloads): "
            read -r dest
            dest="${dest:-./downloads}"
            mkdir -p "$dest"
            download_item "$DEL/$subfolder/$PICKED" "$dest"
          fi
        fi
        ;;
      q|Q) exit 0 ;;
      *) say "Invalid selection." ;;
    esac
  done
}

main_menu