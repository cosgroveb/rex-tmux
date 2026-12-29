# How to install rex-tmux

Install rex-tmux on the machine where Rex loads your shortcuts.
If you use a plugin manager, skip to [Amber](#amber) or [Clutch](#clutch-untested).
We test the direct install and Amber in [CI](https://github.com/cosgroveb/rex-tmux/actions/workflows/ci.yml).

On macOS, your [Rex configuration directory](https://www.superlogical.com/rex/docs/customize/config#file-location)
is `$XDG_CONFIG_HOME/rex` or `~/.config/rex` if you haven't set
`XDG_CONFIG_HOME`.

## Direct install

1. Create your Rex configuration directory if necessary. From that
   directory, clone rex-tmux beside `init.lua`.

   ```sh
   git clone https://github.com/cosgroveb/rex-tmux.git
   ```

2. Add this line to `init.lua`. If the file doesn't exist, create it.

   ```lua
   -- $XDG_CONFIG_HOME/rex/init.lua
   require("rex-tmux").setup()
   ```

3. Check the configuration and reload Rex.

   ```sh
   rex config check && rex config reload
   ```

## Amber

1. In `init.lua`, add `"cosgroveb/rex-tmux"` to the `plugins` list in
   your [Amber](https://github.com/rawnly/amber) configuration.

   ```lua
   -- $XDG_CONFIG_HOME/rex/init.lua
   amber.setup({
     plugins = {
       "cosgroveb/rex-tmux",
     },
   })
   ```

2. Reload Rex so Amber sees the new entry. Then install the plugin.

   ```sh
   rex config reload && amber install
   ```

## Clutch (untested)

1. If [Clutch](https://github.com/kevinswiber/clutch.rex) imports
   `plugins`, save this file as `plugins/rex-tmux.lua` under your Rex
   configuration directory.

   ```lua
   -- $XDG_CONFIG_HOME/rex/plugins/rex-tmux.lua
   return {
     "cosgroveb/rex-tmux",
     lazy = false,
     opts = {},
   }
   ```

2. Run `rex config reload`. In the Rex Command Palette, choose **Plugins: Install**.
3. Open **Plugins: Status** and check that Clutch lists `rex-tmux` without errors.

## Check the shortcuts

In a local shell outside tmux, press **Ctrl-B**, release both keys, then
press **c**. Rex opens a tab. With the default tmux bindings, the same
keys open a window inside tmux.

If you use a different tmux prefix, [change the Rex prefix](configure.md)
to match.
