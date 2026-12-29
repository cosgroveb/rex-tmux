# How to change the prefix and shortcuts

Edit your Rex configuration to match the keys you use in tmux.
These changes affect Rex only.

## Use Ctrl-A as the prefix

If tmux uses **Ctrl-A**, set both [prefix options](options.md) in rex-tmux.

1. For a direct install, replace the existing `setup()` call in `init.lua`.

   ```lua
   -- $XDG_CONFIG_HOME/rex/init.lua
   require("rex-tmux").setup({
     prefix = "ctrl+a",
     force_rex = "cmd+ctrl+a",
   })
   ```

   If you use Amber, replace the string in the `plugins` list with a
   table. Amber calls `setup` for you.

   ```lua
   -- $XDG_CONFIG_HOME/rex/init.lua
   amber.setup({
     plugins = {
       {
         "cosgroveb/rex-tmux",
         opts = { prefix = "ctrl+a", force_rex = "cmd+ctrl+a" },
       },
     },
   })
   ```

   If you use Clutch, copy the same `opts` line into `plugins/rex-tmux.lua`
   in place of `opts = {},`.

2. Run `rex config check && rex config reload`.
3. In tmux on macOS, press **Ctrl-A** then **c** to open a tmux window.
   Press **Command-Ctrl-A** then **c** to open a Rex tab.

## Split panes with s and v

1. [Install rex-tmux](install.md) before you add custom bindings.
   In `init.lua`, put these lines after the call to `setup` for rex-tmux
   or your plugin manager.

   ```lua
   -- $XDG_CONFIG_HOME/rex/init.lua
   local tmux = require("rex-tmux")

   rex.bind(tmux.mode .. "s", "pane.split.down")
   rex.bind(tmux.mode .. "v", "pane.split.right")
   ```

2. Run `rex config check && rex config reload`.
3. Outside tmux, press your prefix then **s**. Rex splits the pane down
   instead of opening the session chooser. Your prefix then **v** splits
   the pane to the right.

## Remove a shortcut

To disable the [default shortcut](shortcuts.md) for pane zoom, add
[`rex.unbind`](https://www.superlogical.com/rex/docs/customize/key-modes)
after setup.

```lua
-- $XDG_CONFIG_HOME/rex/init.lua
local tmux = require("rex-tmux")
rex.unbind(tmux.mode .. "z")
```

Run `rex config check && rex config reload`. Outside tmux, pressing your
prefix then **z** leaves the pane size unchanged.
