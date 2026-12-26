#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
unset TMUX
export TERM=xterm-256color
tmp=$(mktemp -d)
sock="$tmp/tmux"
tmux -D -S "$sock" -f /dev/null &
server=$!
cleanup() {
    local status=0
    if kill -0 "$server" 2>/dev/null; then kill "$server"; fi
    wait "$server" || status=$?
    rm -rf "$tmp"
    return "$status"
}
trap cleanup EXIT
for _ in {1..100}; do
    if [[ -S "$sock" ]]; then break; fi
    sleep 0.02
done

run_tmux() { tmux -N -S "$sock" "$@"; }
run_tmux set-option -g default-shell /bin/sh
run_tmux set-option -g default-command 'exec sleep 120'
events=(client-session-changed client-detached)
for event in "${events[@]}"; do
    run_tmux set-hook -g "${event}[1]" 'display-message existing1'
    run_tmux set-hook -g "${event}[102]" 'display-message existing102'
done
run_tmux set-hook -ag client-session-changed 'display-message state=idle:id=rex-tmux-attachment-test'
run_tmux set-hook -ag client-detached 'display-message state=clear:id=rex-tmux-attachment-test'

reload_hooks() {
    local event hooks
    run_tmux source-file "$PWD/tmux/rex-tmux.conf"
    for event in "${events[@]}"; do
        hooks=$(run_tmux show-hooks -g "$event")
        if [[ $(grep -c 'run-shell .*id=rex-tmux-attachment' <<< "$hooks") != 1 ]]; then
            echo "Expected one Rex hook in $hooks" >&2
            exit 1
        fi
        grep -q 'display-message existing1$' <<< "$hooks"
        grep -q 'display-message state=.*id=rex-tmux-attachment-test$' <<< "$hooks"
    done
}

python3 -I - "$sock" <<'PY'
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

command = ["tmux", "-N", "-S", sys.argv[1], "source-file", "tmux/rex-tmux.conf"]
with ThreadPoolExecutor(max_workers=2) as pool:
    clients = [pool.submit(subprocess.run, command, check=True, timeout=5) for _ in range(2)]
    for client in clients:
        client.result()
PY
reload_hooks
for event in "${events[@]}"; do
    hooks=$(run_tmux show-hooks -g "$event")
    grep -q 'display-message existing102$' <<< "$hooks"
    run_tmux set-hook -gu "${event}[102]"
done
reload_hooks

# A session can hide the global hooks with its own settings.
run_tmux new-session -d -s other
run_tmux set-hook -t other client-detached 'display-message local'
reload_hooks
hooks=$(run_tmux show-hooks -t other client-detached)
grep -q 'display-message local$' <<< "$hooks"

# Move the custom hook to the global list so other inherits both hooks.
run_tmux set-hook -ag client-detached 'display-message local'
run_tmux set-hook -u -t other client-detached
reload_hooks
hooks=$(run_tmux show-hooks -g client-detached)
grep -q 'display-message local$' <<< "$hooks"

python3 -I - "$sock" <<'PY'
import os
import re
import select
import subprocess
import sys
import time

tmux = ["tmux", "-N", "-S", sys.argv[1]]
idle = b"\x1b]7501;state=idle:id=rex-tmux-attachment:app=tmux\x07"
clear = b"\x1b]7501;state=clear:id=rex-tmux-attachment\x07"


def read_until(master, marker, operation):
    data = bytearray()
    deadline = time.monotonic() + 5
    while marker not in data:
        timeout = max(0, deadline - time.monotonic())
        if not select.select([master], [], [], timeout)[0]:
            raise AssertionError(f"{operation}: missing {marker!r} in {data!r}")
        data.extend(os.read(master, 65536))
    return data


for operation, session in (
    ("create default", "default"),
    ("reattach to default", "default"),
    ("attach to other", "other"),
):
    master, slave = os.openpty()
    try:
        subprocess.run(["stty", "rows", "24", "cols", "80"], stdin=slave, check=True)
        client = subprocess.Popen(tmux + ["new-session", "-A", "-s", session],
                                  stdin=slave, stdout=slave, stderr=slave)
        try:
            output = read_until(master, idle, operation)
            subprocess.run(tmux + ["detach-client", "-t", os.ttyname(slave)], check=True)
            output += read_until(master, clear, "detach after " + operation)
            assert client.wait(timeout=5) == 0, operation
            records = re.findall(rb"\x1b\]7501;[^\x07]*\x07", output)
            assert records == [idle, clear], (operation, records)
        finally:
            if client.poll() is None:
                client.kill()
            client.wait()
    finally:
        os.close(master)
        os.close(slave)
PY
