# Setup options

`require("rex-tmux").setup()` registers the [Rex shortcuts](shortcuts.md)
with their defaults. The function accepts one optional Lua table and returns
the module. A second call during the same configuration load fails.

| Option | Default | Effect |
| --- | --- | --- |
| `prefix` | `"ctrl+b"` | Sets the prefix in Rex. Choose the same prefix you use in tmux. |
| `force_rex` | `"ctrl+cmd+b"` | Selects one Rex command regardless of the program in the pane. |
| `passthrough` | `{}` | Lists programs that always receive `prefix` when they run in the foreground. |

## Key combinations

`prefix` and `force_rex` each accept a single
[Rex key combination](https://www.superlogical.com/rex/docs/customize/keyboard-shortcuts).
Changing one leaves the other unchanged. The two keys must differ.
Rex treats `"Control+B"` and `"ctrl+b"` as the same key.

The terminal must be able to receive `prefix`. Command and Caps Lock are
valid in `force_rex` only.

## Program names

`passthrough` accepts a list of nonempty strings. Each name must match the
foreground program name exactly. For example, `{ "ssh" }` sends the prefix
through [SSH](ssh.md) even at a remote shell prompt.

## Custom bindings

The module exports `mode`, the string `"rex_prefix/"`.
[Custom bindings](configure.md) use `mode` before the command key.
For example, `"rex_prefix/s"` names the **s** shortcut after either prefix
when Rex handles the command.
