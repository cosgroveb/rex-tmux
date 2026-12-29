# How to use tmux over SSH

If you run `ssh` in a Rex pane, choose when to send your prefix through
SSH. Rex sees `ssh` in the pane even when tmux runs on the remote machine.

If you connect to a remote Rex server, skip these steps. rex-tmux checks
the program in the pane on that server.

## Use Ctrl-B for Rex until you attach to tmux

Set up two tmux hooks on the remote machine. One runs when you attach to
tmux. The other runs when you detach. Both use
[OSC 7501](https://www.superlogical.com/rex/docs/build/program-status),
the Rex program status protocol, to tell Rex about the change over the
same SSH connection as your terminal output.

If [`passthrough`](options.md) includes `"ssh"`, remove that entry and
reload Rex first.

1. On the remote machine, save
   [rex-tmux.conf](https://raw.githubusercontent.com/cosgroveb/rex-tmux/main/tmux/rex-tmux.conf)
   as `~/.config/tmux/rex-tmux.conf`. Create the directory if necessary.
2. Add this line to the remote tmux configuration, usually `~/.tmux.conf`.

   ```tmux
   source-file ~/.config/tmux/rex-tmux.conf
   ```

3. If tmux already runs on the remote machine, load the hooks there.

   ```sh
   tmux source-file ~/.config/tmux/rex-tmux.conf
   ```

4. If you're already in tmux, run `tmux detach-client` and then `tmux attach`
   to trigger the hook. Otherwise, start tmux.

With the default bindings, **Ctrl-B** then **c** opens a tmux window.
Press **Ctrl-B** then **d** to detach. At the remote shell prompt,
**Ctrl-B** then **c** opens a Rex tab.

## Always send Ctrl-B through SSH

If you want SSH to receive the prefix even outside tmux, skip the hooks.

1. Add `ssh` to [`passthrough`](options.md) in your local Rex configuration.
   For a direct install with the default keys, replace the `setup` call.

   ```lua
   -- $XDG_CONFIG_HOME/rex/init.lua
   require("rex-tmux").setup({
     passthrough = { "ssh" },
   })
   ```

2. Run `rex config check && rex config reload` locally.
3. Connect with `ssh`. On macOS, press **Command-Ctrl-B** then **c**
   to open a Rex tab without sending keys through SSH.
