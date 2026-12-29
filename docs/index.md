# rex-tmux

rex-tmux is a [Rex](https://www.superlogical.com/rex) plugin that lets
you use the same keys in Rex and tmux.
The prefix is the first key combination in a shortcut. With the default
bindings, **Ctrl-B** is the prefix for both.

| Where you are | Keys | What opens |
| --- | --- | --- |
| In a shell outside tmux | **Ctrl-B** then **c** | A Rex tab |
| In tmux | **Ctrl-B** then **c** | A tmux window |
| In tmux with Rex on macOS | **Command-Ctrl-B** then **c** | A Rex tab |

When you press **Ctrl-B**, rex-tmux checks the focused pane. In tmux,
tmux gets the prefix and handles the next key. Otherwise, Rex waits for
one command. **Command-Ctrl-B** skips that check.

## Install and use rex-tmux

- [Install rex-tmux](install.md) with Git, Amber or Clutch.
- [Look up a Rex shortcut](shortcuts.md) to split a pane, select a tab or switch sessions.
- [Change the prefix and shortcuts](configure.md) to match your tmux bindings.
- [Use tmux over SSH](ssh.md) to open a remote tmux window with **Ctrl-B** then **c**.
- [Check the setup options](options.md) for the defaults and accepted values.
