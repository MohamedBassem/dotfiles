#!/usr/bin/env bash
# Thumbs for Rex. The `thumbs` action in ../init.lua runs this script in a
# floating layer placed exactly over the source pane, so the hints line up with
# the text under them and the surrounding panes keep their size. When the
# script exits, Rex closes the block and its layer.
#
# Usage: picker.sh SESSION_ID BLOCK_ID ROWS
set -euo pipefail

session="${1:?thumbs: missing session id}"
target="${2:?thumbs: missing block id}"
rows="${3:?thumbs: missing row count}"

rex="${REX_BIN_DIR:+$REX_BIN_DIR/}rex"
thumbs_dir="${REX_THUMBS_DIR:-${HOME}/.tmux/plugins/tmux-thumbs}"
thumbs="$thumbs_dir/target/release/thumbs"
sender="$thumbs_dir/target/release/tmux-thumbs"

# GNU stty on macOS can fail to restore the saved PTY attributes. Prefer
# macOS's native stty when available.
stty_bin="stty"
if [ "$(uname -s)" = Darwin ]; then
  stty_bin="/bin/stty"
fi

# macOS ships Bash 3.2, whose read builtin only accepts integer timeouts.
key_timeout=0.05
escape_timeout=0.02
if [ "${BASH_VERSINFO[0]}" -lt 4 ]; then
  key_timeout=1
  escape_timeout=1
fi

work="$(mktemp -d "${TMPDIR:-/tmp}/rex-thumbs.XXXXXX")"
capture="$work/capture"
result="$work/result"
input_socket="$work/input"
old_stty=""
thumbs_pid=""
reader_pid=""

stop_reader() {
  if [ -n "$reader_pid" ]; then
    kill "$reader_pid" 2>/dev/null || true
    wait "$reader_pid" 2>/dev/null || true
    reader_pid=""
  fi
}

cleanup() {
  stop_reader
  if [ -n "$thumbs_pid" ] && kill -0 "$thumbs_pid" 2>/dev/null; then
    kill "$thumbs_pid" 2>/dev/null || true
    wait "$thumbs_pid" 2>/dev/null || true
  fi
  if [ -n "$old_stty" ]; then
    "$stty_bin" "$old_stty" </dev/tty 2>/dev/null || true
  fi
  printf '\033[0m\033[?25h'
  rm -rf "$work"
  # Hand focus back to the source pane before the layer disappears.
  "$rex" focus -s "$session" "$target" >/dev/null 2>&1 || true
}
trap cleanup EXIT
trap 'exit 130' HUP INT TERM

if [ ! -x "$thumbs" ] || [ ! -x "$sender" ]; then
  if [ ! -f "$thumbs_dir/Cargo.toml" ]; then
    echo "thumbs: tmux-thumbs checkout not found at $thumbs_dir" >&2
    exit 1
  fi
  cargo build --release --manifest-path "$thumbs_dir/Cargo.toml" >&2
fi

# Rex captures the scrollback and the screen together, and this Rex has no
# option for the visible screen alone. The text capture drops trailing blank
# rows, but the vt capture keeps every row: each ends in \r\n except the last,
# which is left out when it's blank. That gives the index of the bottom row,
# and the visible screen is the ROWS lines that end there.
"$rex" capture -s "$session" -b "$target" >"$work/text"
"$rex" capture -s "$session" -b "$target" --format vt >"$work/vt"
total="$(tr -cd '\n' <"$work/vt" | wc -c | tr -d ' ')"
if [ "$(tail -c 2 "$work/vt" | od -An -tx1 | tr -d ' \n')" = "0d0a" ]; then
  total=$((total + 1))
fi
start=$((total - rows + 1))
if [ "$start" -lt 1 ]; then
  start=1
fi
sed -n "${start},${total}p" "$work/text" >"$capture"

# --reverse gives the shortest hints to the bottom of the screen, where the
# most recent output is.
"$thumbs" \
  --format '%U:%H' \
  --reverse \
  --target "$result" \
  --input-socket "$input_socket" \
  <"$capture" &
thumbs_pid="$!"

while [ ! -S "$input_socket" ]; do
  if ! kill -0 "$thumbs_pid" 2>/dev/null; then
    wait "$thumbs_pid" || true
    exit 0
  fi
  sleep 0.01
done

old_stty="$("$stty_bin" -g </dev/tty)"
"$stty_bin" raw -echo </dev/tty

# Read keys separately so completion never waits for another keyboard timeout.
read_input() {
  while kill -0 "$thumbs_pid" 2>/dev/null; do
    key=""
    # Keep reads bounded so the input worker can be stopped during cleanup.
    if IFS= read -r -s -n 1 -t "$key_timeout" key </dev/tty; then
      :
    else
      read_status=$?
      # Bash 3 reports timeouts as 1; newer Bash versions use a signal status.
      if [ "$read_status" -gt 128 ] \
        || { [ "${BASH_VERSINFO[0]}" -lt 4 ] && [ "$read_status" -eq 1 ]; }; then
        sleep 0.01
        continue
      fi
      break
    fi

    event=""
    case "$key" in
      $'\003') event="esc" ;;
      $'\010' | $'\177') event="backspace" ;;
      "") event="enter" ;;
      " ") event="space" ;;
      $'\033')
        second=""
        third=""
        if IFS= read -r -s -n 1 -t "$escape_timeout" second </dev/tty \
          && [ "$second" = "[" ] \
          && IFS= read -r -s -n 1 -t "$escape_timeout" third </dev/tty; then
          case "$third" in
            A) event="up" ;;
            B) event="down" ;;
            C) event="right" ;;
            D) event="left" ;;
            *) event="esc" ;;
          esac
        else
          event="esc"
        fi
        ;;
      [a-zA-Z]) event="hint:$key" ;;
    esac

    if [ -n "$event" ]; then
      "$sender" --input-socket "$input_socket" --send-input "$event" 2>/dev/null || break
    fi
  done
  # A failed reader must not leave the matcher waiting forever.
  kill "$thumbs_pid" 2>/dev/null || true
}
read_input &
reader_pid="$!"

wait "$thumbs_pid" || true
stop_reader
# A failed restore must not discard a completed selection. Cleanup retries
# it on exit if needed.
if "$stty_bin" "$old_stty" </dev/tty; then
  old_stty=""
fi

if [ ! -s "$result" ]; then
  exit 0
fi

selected=""
paste=0
count=0
while IFS=: read -r upcase value || [ -n "${upcase}${value}" ]; do
  if [ "$count" -gt 0 ]; then
    selected="$selected $value"
  else
    selected="$value"
  fi
  if [ "$upcase" = "true" ]; then
    paste=1
  fi
  count=$((count + 1))
done <"$result"

if [ "$count" -gt 1 ]; then
  paste=1
fi

# On a local Mac, use the system pasteboard directly: Rex's OSC 52 clipboard
# forwarding from floating panes may fail even before the layer closes.
if command -v pbcopy >/dev/null 2>&1; then
  printf '%s' "$selected" | pbcopy || true
fi

# Also emit OSC 52 for attached clients, including on another machine.
encoded="$(printf '%s' "$selected" | base64 | tr -d '\n')"
printf '\033]52;c;%s\a' "$encoded"

if [ "$paste" -eq 1 ]; then
  printf '%s' "$selected" | "$rex" send -s "$session" -b "$target" >/dev/null
fi
