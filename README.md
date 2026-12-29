# rex-tmux

[![CI](https://github.com/cosgroveb/rex-tmux/actions/workflows/ci.yml/badge.svg)](https://github.com/cosgroveb/rex-tmux/actions/workflows/ci.yml)  [Documentation](docs/index.md)

Press **Ctrl-B** then **c** in a shell to open a Rex tab. In tmux, the same
keys open a tmux window. To open a Rex tab from inside tmux, press
**Command-Ctrl-B** then **c**.

If you've remapped your tmux prefix, [change the keys](#configuration) to match.

## Install

From your [Rex configuration directory](https://www.superlogical.com/rex/docs/customize/config#file-location)
(`$XDG_CONFIG_HOME/rex` or `~/.config/rex`), run:

```sh
git clone https://github.com/cosgroveb/rex-tmux.git
echo 'require("rex-tmux").setup()' >> init.lua
rex config reload
```

### Amber

Add rex-tmux to your [Amber](https://github.com/rawnly/amber) plugins.

```lua
-- $XDG_CONFIG_HOME/rex/init.lua
amber.setup({
  plugins = {
    "cosgroveb/rex-tmux",
  },
})
```

```sh
rex config reload
amber install
```

### Clutch (untested)

Add rex-tmux to your [Clutch](https://github.com/kevinswiber/clutch.rex) plugins.

```lua
-- $XDG_CONFIG_HOME/rex/plugins/rex-tmux.lua
return {
  "cosgroveb/rex-tmux",
  lazy = false,
  opts = {},
}
```

## Rex shortcuts

Press **Ctrl-B** followed by one of the keys below. Inside tmux, use
**Command-Ctrl-B** instead.

| Key after the prefix | Rex action |
| --- | --- |
| `c` | Open a tab. |
| `n` | Select the next tab. |
| `p` | Select the previous tab. |
| `0`–`9` | Select a tab by position. `0` selects the first tab. |
| `,` | Rename the tab. |
| `%` | Split right. |
| `"` | Split down. |
| Arrow keys | Focus the adjacent pane. |
| `z` | Toggle pane zoom. |
| `[` | Enter copy mode. |
| `s` | Choose a session. |
| `Ctrl-B` | Send the shared prefix to the pane. |

## Configuration

If you've remapped your tmux prefix to Ctrl-A, replace the `setup` call
in `init.lua` with this one.

```lua
-- $XDG_CONFIG_HOME/rex/init.lua
require("rex-tmux").setup({
  prefix = "ctrl+a",
  force_rex = "cmd+ctrl+a",
})
```

Use **Ctrl-A** everywhere. Hold **Command** when you want Rex to handle a
command from inside tmux.

### Passthrough

If you always use tmux over SSH, add this line to your `setup` options.

```lua
passthrough = { "ssh" },
```

Rex will pass your prefix through to SSH even when you're outside tmux.

## Custom bindings

Add your own [Rex bindings](https://www.superlogical.com/rex/docs/customize/keyboard-shortcuts)
after `setup`. Your bindings take precedence over the defaults.

```lua
-- $XDG_CONFIG_HOME/rex/init.lua
local tmux = require("rex-tmux")

rex.bind(tmux.mode .. "s", "pane.split.down")
rex.bind(tmux.mode .. "v", "pane.split.right")
rex.bind(tmux.mode .. "r", "client.tab.rename")
```

## tmux over SSH

If you're using a remote Rex server, you can skip this section.

When you SSH into another machine, Rex sees `ssh`. It has no idea you're
running tmux.

Copy [rex-tmux.conf](tmux/rex-tmux.conf) to `~/.config/tmux/rex-tmux.conf`
on the remote machine and source it from your `.tmux.conf`.

```tmux
source-file ~/.config/tmux/rex-tmux.conf
```

The hooks use [OSC 7501](https://www.superlogical.com/rex/docs/build/program-status)
to tell Rex when you attach to and detach from tmux. The escape sequences
travel back over the same SSH connection as your terminal output.

## Tests

Run `make test`.
