# rex-tmux

Press **Ctrl-B** then **c** in a shell to open a Rex tab. In an attached tmux
client, the same keys open a tmux window. To open a Rex tab from inside tmux,
press **Ctrl-Command-B** then **c**.

The first keystroke is the *leader* in Rex and the *prefix* in tmux.
By default, Rex and tmux share Ctrl-B (`leader = "ctrl+b"`).
Ctrl-Command-B (`rex_leader = "ctrl+cmd+b"`) goes straight to Rex on macOS.

## Install

Choose one method. Git needs read access to the private `cosgroveb/rex-tmux`
repository on the machine that runs Rex. The direct example uses SSH.
Amber and Clutch use HTTPS by default.

### Git

Clone the repository beside your Rex config file.

```sh
git clone git@github.com:cosgroveb/rex-tmux.git ~/.config/rex/rex-tmux
```

Add this line to `~/.config/rex/init.lua`.

```lua
require("rex-tmux").setup()
```

Check and reload the config.

```sh
rex config check && rex config reload
```

To update, run `git -C ~/.config/rex/rex-tmux pull --ff-only`, then check
and reload again.

### Amber

For the [Amber installer](https://github.com/rawnly/amber#-quick-start),
use the path below. For Homebrew, use the `dofile` line from
`brew info amber-rex`. If you have a `plugins` list, add the entry there.

```lua
local amber = dofile(os.getenv("HOME") .. "/.local/share/rex/amber/amber.lua")
amber.setup({
  plugins = {
    { "cosgroveb/rex-tmux", opts = {} },
  },
})
```

Reload Rex so Amber can read the list, then install the missing plugins.

```sh
rex config reload && amber install
```

To update, run `amber update cosgroveb/rex-tmux`. Amber reloads Rex after
an install or update.

### Clutch (untested)

If you use the [Clutch quick start](https://github.com/kevinswiber/clutch.rex#quick-start),
save this file as `~/.config/rex/plugins/rex-tmux.lua`. Set `lazy = false` so
Clutch registers the shortcuts at startup.

```lua
return {
  "cosgroveb/rex-tmux",
  main = "rex-tmux",
  lazy = false,
  opts = {},
}
```

Run `rex config reload`, then choose **Plugins: Install** in the Command
Palette. Check **Plugins: Status** for `rex-tmux`. With the default Clutch
paths, use this command to update `rex-tmux`.

```sh
rex do ~/.local/share/rex/clutch/clutch.rex/bin/clutch.lua \
  --args '{"cmd":"update","plugin":"rex-tmux"}'
```

## Rex shortcuts

In a shell outside tmux, try Ctrl-B then c. If no tab opens, run `rex keymap`
and look for `rex_prefix/c` bound to `client.tab.new`. Check for a conflicting
[shortcut in the app](https://www.superlogical.com/rex/docs/customize/keyboard-shortcuts#how-shortcuts-are-resolved).

Rex accepts one command after the leader. If tmux gets the leader, tmux
handles the next key.

| Key after the leader | Rex action |
| --- | --- |
| `c`, `n`, `p` | Open a tab, go to the next tab, or go to the previous tab. |
| `0` to `9` | Select a tab by position. `0` selects the first tab and `9` the tenth. |
| `,` | Rename the tab. |
| `%` (US Shift-5) | Split right. |
| `"` (US Shift-apostrophe) | Split down. |
| Arrow keys | Focus the adjacent pane. |
| `z` | Toggle pane zoom. |
| `[` | Enter copy mode. |
| `s` | Choose a session. |
| Shared leader | Send the shared leader to the pane. |

## Change the keys

Call `setup` once per config load. For a direct install, replace the original
call with the example below. With [Amber](https://github.com/rawnly/amber/blob/main/docs/plugin-authoring.md)
or [Clutch](https://github.com/kevinswiber/clutch.rex/blob/main/docs/writing-plugins.md),
put the same options in `opts`. The manager calls `setup` for you.

```lua
require("rex-tmux").setup({
  leader = "ctrl+a",
  rex_leader = "ctrl+cmd+a",
  passthrough = { "mosh-client" },
})
```

Set `leader` to your tmux prefix. Choose two distinct single keystrokes.
The shared leader cannot include Command or Caps Lock (`[CapsLock]`).
Changing `leader` leaves `rex_leader` unchanged.
A valid Rex shortcut can produce no input in the current terminal mode.
Test your shared leader inside tmux with a command such as `c`.

Repeating the shared leader takes priority over a default command. For
example, if you choose Left as the leader, Left twice sends Left to the
pane. To restore the focus command, bind it to another key.

By default, `passthrough` is empty. A foreground program whose name matches
an entry gets the shared leader even when no tmux client is attached.

Install the plugin before you add personal shortcuts. To split down with
`s`, add these lines to your Rex `init.lua` after the plugin or manager
setup call. Rex tries the later binding first.

```lua
local tmux = require("rex-tmux")
rex.bind(tmux.mode .. "s", "pane.split.down")
```

To remove the session chooser as a fallback, put
`rex.unbind(tmux.mode .. "s")` before `rex.bind`. Check and reload the
config. In `rex keymap`, look for `pane.split.down` first under `rex_prefix/s`.

## Optional tmux hooks for SSH

Rex checks the foreground process on the server that owns the pane. Local
and native remote Rex sessions can detect an attached tmux client without
hooks. In a plain SSH session, Rex sees `ssh`.

Before attaching to tmux, run `tty` in the remote shell. The hooks support
terminal paths that match `/dev/ttys[0-9]*` or `/dev/pts/[0-9]*`. For other
paths or a host without hooks, press the shared leader twice, then the
tmux command key. With the defaults, Ctrl-B twice then c opens a tmux window.

For automatic detection over SSH, copy [the hooks](tmux/rex-tmux.conf) to
`~/.config/tmux/rex-tmux.conf` on the remote host. Add this line to the
remote tmux config.

```tmux
source-file ~/.config/tmux/rex-tmux.conf
```

The global `client-session-changed` hook reports the attachment to Rex.
The global `client-detached` hook clears the report. A session-specific
hook for either event hides the global hooks for that event. If the detach
hook cannot run, Rex can keep sending the leader to the remote shell.

For commands that should run in all sessions, use `set-hook -ag` in your
tmux config. The `-g` flag sets a global hook and `-a` keeps the existing
hooks. Move any commands you need before clearing a session override.
For example, after moving the detach commands for session `work`, run
`tmux set-hook -u -t work client-detached` to restore the global hooks.

If tmux is running on the remote host, run
`tmux source-file ~/.config/tmux/rex-tmux.conf`, then detach and reattach.
Try Ctrl-B then c inside tmux. You should get a tmux window. Detach and
try again from the remote shell. You should get a Rex tab.

## Tests

Run these commands from the repository root. The hook test needs Bash,
tmux and Python 3. The installation tests need the Rex CLI and `jq`.
Keep the Mac app connected to check its actions.

```sh
lua tests/keybindings.lua
bash tests/hooks.sh
bash tests/install.sh manual
```

The Amber test also needs Git and the matching `amber` command on your
`PATH`. Set `AMBER_LUA` to the path from your Amber installation.

```sh
AMBER_LUA=/absolute/path/to/amber.lua bash tests/install.sh amber
```
