#!/usr/bin/env lua
package.path = "lua/?/init.lua"

-- Model just the Rex parser results needed by these tests.
local canonical = {
    ["Control+B"] = "ctrl+b",
    ["Option+Control+B"] = "ctrl+alt+b",
    ["ctrl+escape"] = "ctrl+esc",
    ["Command+A"] = "cmd+a",
    ["Left"] = "left",
    ["ctrl"] = false,
    ["ctrl+unknown"] = false,
}

local function fixture()
    local keys, bindings, actions, modes = {}, {}, {}, {}
    local pane = { keys = keys, modes = modes, actions = actions }

    local function server(label)
        return { block = { call = function(flavor, method, args)
            assert(pane.server == label, "wrong Rex server")
            assert(flavor == "com.superlogical.terminal")
            assert(args.session_id == "session:5" and args.block_id == "block:3")
            if method == "process" then return { foreground = pane.foreground } end
            if method == "input_mode" then return pane.tty end
            if method == "program_status" then return { records = pane.records } end
            error("unexpected method " .. method)
        end } }
    end

    rex = server(nil)
    rex.server = server
    rex.mode = function(name, opts) modes[name] = opts end
    rex.action = function(action) actions[action.name] = action.run end
    rex.bindings = function() return bindings end
    rex.bind = function(key, action, args)
        if canonical[key] == false then return end
        key = canonical[key] or key
        local mode, chord = key:match("^([%w_]+)/(.+)$")
        local binding = { key = chord or key, mode = mode, action = action, args = args }
        keys[key] = binding
        table.insert(bindings, binding)
    end
    rex.unbind = function(binding)
        assert(table.remove(bindings) == binding)
        local prefix = binding.mode and binding.mode .. "/" or ""
        keys[prefix .. binding.key] = nil
    end
    rex.client = { queue = function(action, args)
        assert(not pane.sent, "queued two actions")
        pane.sent = { action = action, args = args }
    end }

    function pane.press(key, expected)
        pane.sent = nil
        local binding = assert(keys[key], key)
        local run = actions[binding.action]
        if run then
            run({ session_id = "session:5", block_id = "block:3", server = pane.server })
        else
            rex.client.queue(binding.action, binding.args)
        end
        assert(pane.sent and pane.sent.action == expected, key .. " should invoke " .. expected)
        return pane.sent.args
    end

    package.loaded["rex-tmux"] = nil
    local module = require("rex-tmux")
    assert(not next(keys) and not next(actions) and not next(modes))
    return module, pane
end

local function invalid(options, message)
    local module, pane = fixture()
    local ok, err = pcall(module.setup, options)
    assert(not ok and tostring(err):match(message), tostring(err))
    assert(not next(pane.keys) and not next(pane.actions) and not next(pane.modes))
end

invalid(false, "options")
invalid({ unknown = "a" }, "unknown rex%-tmux option: unknown")
invalid({ leader = "ctrl+a", prefix = "ctrl+a" }, "leader and prefix")
invalid({ rex_leader = "ctrl+a", force_rex = "ctrl+b" }, "rex_leader and force_rex")
invalid({ leader = false }, "prefix")
invalid({ rex_leader = false }, "force_rex")
invalid({ prefix = "ctrl+b", force_rex = "Control+B" }, "prefix")
invalid({ prefix = "ctrl+alt+b", force_rex = "Option+Control+B" }, "prefix")
invalid({ prefix = "ctrl+escape", force_rex = "ctrl+esc" }, "prefix")
invalid({ prefix = "Command+A" }, "prefix")
invalid({ prefix = "[CapsLock]" }, "prefix")
invalid({ prefix = "ctrl+[CapsLock]" }, "prefix")
for _, key in ipairs({ false, {}, "", " ", "ctrl", "ctrl+unknown", "copy/a", "a>b", "a>>" }) do
    invalid({ prefix = key }, "prefix")
    invalid({ force_rex = key }, "force_rex")
end
for _, names in ipairs({ false, "ssh", { 42 }, { " " }, { ssh = true }, { [2] = "ssh" } }) do
    invalid({ passthrough = names }, "passthrough")
end

for _, key in ipairs({ "ctrl+/", ">" }) do
    local module, client = fixture()
    module.setup({ prefix = key })
    assert(client.press(module.mode .. key, "pane.send_key").key == key)
end
for _, key in ipairs({ "[CapsLock]", "ctrl+[CapsLock]", "ctrl+>" }) do
    local module, client = fixture()
    module.setup({ force_rex = key })
    assert(client.press(key, "client.mode.enter").once)
end

local M, pane = fixture()
assert(M.mode == "rex_prefix/" and M.setup() == M)
assert(not pcall(M.setup))
local mode, press = M.mode, pane.press
assert(pane.modes.rex_prefix.exclusive)
for key, action in pairs({
    c = "client.tab.new", n = "client.tab.next", p = "client.tab.previous",
    [","] = "client.tab.rename", ["shift+5"] = "pane.split.right", ["shift+'"] = "pane.split.down",
    z = "pane.zoom", ["["] = "pane.copy_mode.enter", s = "session.switch",
}) do
    press(mode .. key, action)
end
for _, direction in ipairs({ "left", "right", "up", "down" }) do
    press(mode .. direction, "pane.focus." .. direction)
end
for digit = 0, 9 do
    assert(press(mode .. digit, "client.tab.goto").index == digit + 1)
end
rex.bind(mode .. "s", "pane.split.down")
press(mode .. "s", "pane.split.down")

local enter, send = "client.mode.enter", "pane.send_key"
local function shared(expected)
    local args = press("ctrl+b", expected)
    if expected == enter then
        assert(args.once and args.name == "rex_prefix")
    else
        assert(args.key == "ctrl+b")
    end
end

shared(enter)
pane.foreground = { name = "sh", pid = 17 }
shared(enter)
assert(press(mode .. "ctrl+b", send).key == "ctrl+b")
local raw = { canonical = false, signals = false, echo = false }
local record = { id = "rex-tmux-attachment", app = "tmux", owner = { name = "ssh", pid = 17 } }
pane.server = "remote"
for _, name in ipairs({ "tmux", "tmux: client" }) do
    pane.foreground.name = name
    pane.tty = raw
    shared(send)
    for flag in pairs(raw) do
        raw[flag] = true
        shared(enter)
        raw[flag] = false
    end
    pane.tty = nil
    shared(enter)
    record.owner.name = name
    pane.records = { {}, record }
    shared(send)
    pane.records = nil
    assert(pane.keys["ctrl+cmd+b"].action == enter)
    assert(press("ctrl+cmd+b", enter).once)
end
pane.foreground.name = "ssh"
pane.tty = raw
shared(enter)
record.owner.name = "ssh"
pane.records = { record }
shared(send)
local function stale(object, field, value)
    local original = object[field]
    object[field] = value
    shared(enter)
    object[field] = original
end
stale(record, "id", "editor")
stale(record, "app", "other")
stale(record, "owner", nil)
stale(record.owner, "name", "tmux")
stale(record.owner, "pid", 18)
pane.foreground.name, record.owner.name = "sh", "sh"
shared(enter)

local custom, client = fixture()
custom.setup({ prefix = "ctrl+a", force_rex = "ctrl+cmd+a", passthrough = { "custom.launcher" } })
client.foreground = { name = "custom.launcher", pid = 20 }
assert(client.press("ctrl+a", send).key == "ctrl+a")
assert(client.keys["ctrl+cmd+a"].action == enter)
assert(client.press("ctrl+cmd+a", enter).once)
assert(client.press(mode .. "ctrl+a", send).key == "ctrl+a")
client.foreground.name = "custom-launcher"
client.press("ctrl+a", enter)
assert(not client.keys["ctrl+b"])

local legacy = { leader = "ctrl+a", rex_leader = "ctrl+cmd+a", passthrough = { "ssh" } }
for _, options in ipairs({ legacy, setmetatable({}, { __index = legacy }) }) do
    local plugin, old = fixture()
    plugin.setup(options)
    old.foreground = { name = "ssh", pid = 20 }
    assert(old.press("ctrl+a", send).key == "ctrl+a")
    assert(old.press(mode .. "ctrl+a", send).key == "ctrl+a")
    assert(old.press("ctrl+cmd+a", enter).once)
end

local arrows, other = fixture()
arrows.setup({ prefix = "Left", force_rex = "ctrl+b" })
assert(other.press(mode .. "left", send).key == "left")
local count = 0
for _, binding in ipairs(rex.bindings()) do
    if binding.mode == "rex_prefix" and binding.key == "left" then count = count + 1 end
end
assert(count == 1)
local fresh, defaults = fixture()
fresh.setup()
defaults.foreground = { name = "custom.launcher", pid = 20 }
defaults.press("ctrl+b", enter)
print("Rex keybindings passed")
