# Rex shortcuts

Outside tmux, **Ctrl-B** tells Rex to wait for one command. On macOS,
**Command-Ctrl-B** does the same inside tmux.

| Key after the prefix | Rex action |
| --- | --- |
| `c` | Open a tab. |
| `n` | Select the next tab. |
| `p` | Select the previous tab. |
| `0` through `9` | Select a tab by position. `0` selects the first tab and `9` selects the tenth. |
| `,` | Rename the current tab. |
| `%` | Split the pane to the right. |
| `"` | Split the pane down. |
| Arrow keys | Focus the adjacent pane. |
| `z` | Toggle pane zoom. |
| `[` | Enter copy mode. |
| `s` | Choose a session. |
| **Ctrl-B** | Send one **Ctrl-B** to the pane. |

Rex ignores keys without a binding while it waits for a command.
[Custom bindings](configure.md) take precedence over the defaults.

## Send the prefix to a program

At a shell prompt outside tmux, **Ctrl-B** twice sends one **Ctrl-B** to
the shell. Inside tmux, your tmux bindings determine what the second key does.

If you [change the prefix](configure.md), the new prefix takes the place of
**Ctrl-B** in the table. If that key already has a default action, sending
the prefix takes precedence.
