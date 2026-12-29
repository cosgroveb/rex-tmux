#!/usr/bin/env bash
set -euo pipefail

case ${1:-} in
    manual) ;;
    amber)
        : "${AMBER_LUA:?Set AMBER_LUA to the absolute path of amber.lua}"
        command -v amber || { echo 'Install the Amber CLI first.' >&2; exit 1; }
        ;;
    *) echo "usage: $0 manual|amber" >&2; exit 2 ;;
esac

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d /tmp/rex-tmux.XXXXXXXX)
pid=
cleanup() {
    if [[ -n $pid ]]; then
        if kill -0 "$pid" 2>/dev/null; then kill "$pid"; fi
        wait "$pid" || echo "Rex server exited with status $?" >&2
    fi
    rm -rf "$tmp"
}
trap cleanup EXIT
trap 'exit 1' INT TERM

cd "$tmp"
rex version
if rex --autostart=false client ls --json > clients.json; then
    mac=$(jq -r 'first(.clients[] | select(.info.kind == "app" and
        .info.platform == "macos" and .connection_state == "connected")) // empty' clients.json)
    if [[ -n $mac ]]; then
        jq -r '"Mac app " + .info.version' <<< "$mac"
        rex --autostart=false -C "$(jq -r .client_id <<< "$mac")" actions --json > actions.json
    fi
fi

unset LUA_PATH LUA_CPATH REX_SERVER REX_CLIENT REX_CONFIG
export HOME="$tmp" XDG_CONFIG_HOME="$tmp/config" XDG_DATA_HOME="$tmp/data" XDG_STATE_HOME="$tmp/state"
config="$tmp/config/rex/init.lua"
endpoint="unix://$tmp/rex.sock"
snapshot="$tmp/snapshot"
module=lua/rex-tmux/init.lua
mkdir -p config/rex "$snapshot/lua/rex-tmux" "$snapshot/tmux"
cp "$root/init.lua" "$snapshot/"
cp "$root/$module" "$snapshot/$module"
cp "$root/tmux/rex-tmux.conf" "$snapshot/tmux/"

if [[ $1 == manual ]]; then
    mv "$snapshot" config/rex/rex-tmux
    cat > "$config" <<'LUA'
local plugin = require("rex-tmux")
local ok, err = pcall(plugin.setup, { prefix = "Control+B", force_rex = "ctrl+b" })
assert(not ok and tostring(err):find("prefix and force_rex both bind ctrl+b", 1, true), err)
plugin.setup({ prefix = "Left", force_rex = "Command+Control+B" })
LUA
    rex config check "$config"
    cat > "$config" <<'LUA'
require("rex-tmux").setup({
  prefix = "ctrl+a",
  force_rex = "cmd+ctrl+a",
})
LUA
    rex config check "$config"
    echo 'require("rex-tmux").setup()' > "$config"
else
    unset GIT_DIR GIT_COMMON_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY
    export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=file
    git init -q -b main "$snapshot"
    git -C "$snapshot" add .
    git -C "$snapshot" -c user.name=Test -c user.email=test@example.invalid commit -qm Fixture
    commit=$(git -C "$snapshot" rev-parse HEAD)
    cat > "$config" <<'LUA'
dofile(os.getenv("AMBER_LUA")).setup({
    root = os.getenv("HOME") .. "/plugins",
    lockfile = os.getenv("HOME") .. "/amber-lock.json",
    auto_update = false,
    plugins = { "cosgroveb/rex-tmux" },
})
LUA
fi

test_rex() {
    rex --autostart=false -S "$endpoint" "$@"
}

rex config check "$config"
rex server run --listen "$endpoint" --config "$config" --state-dir "$tmp/server" \
    --restore=false --log-level warn &
pid=$!
for ((i = 0; i < 100; i++)); do
    if [[ -S rex.sock ]]; then break; fi
    kill -0 "$pid"
    sleep 0.05
done
test_rex server status > /dev/null

if [[ $1 == amber ]]; then
    GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0="url.file://$snapshot.insteadOf" \
        GIT_CONFIG_VALUE_0=https://github.com/cosgroveb/rex-tmux.git \
        amber --server "$endpoint" --plain install
    cmp "$snapshot/$module" "plugins/cosgroveb/rex-tmux/$module"
    jq -e --arg sha "$commit" '.plugins["cosgroveb/rex-tmux"].commit == $sha' amber-lock.json
fi

echo 'rex.bind(require("rex-tmux").mode .. "s", "pane.split.down")' >> "$config"
rex config check "$config"
test_rex config reload
if [[ -f actions.json ]]; then
    keymap=$(test_rex keymap --request - --json < actions.json)
    jq -e --slurpfile client actions.json '
        ([.bindings[].action] - [.actions[].name] - [$client[0].actions[].name]) == []
    ' <<< "$keymap"
else
    echo "No connected Mac app. Skipping client action checks." >&2
    keymap=$(test_rex keymap --json)
fi

jq -e '
    def action($k): [.bindings[] | select(.mode == "rex_prefix" and .keys == [$k])][0].action;
    .diagnostics == [] and
    any(.modes[]; .name == "rex_prefix" and .exclusive) and
    action("c") == "client.tab.new" and
    action("shift+5") == "pane.split.right" and
    action("s") == "pane.split.down"
' <<< "$keymap"
