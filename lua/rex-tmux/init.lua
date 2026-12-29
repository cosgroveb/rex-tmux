local mode = { name = "rex_prefix", once = true }
local M = { mode = mode.name .. "/" }
local configured = false

local function chord(option, value, default)
    if value == nil then return default end
    local message = option .. " must be a single Rex key combination"
    assert(type(value) == "string" and value:find("%S"), message)

    -- Ask Rex to normalize aliases and modifier order. Remove only this temporary binding.
    local index = #rex.bindings() + 1
    rex.bind(value, "pane.zoom")
    local binding = assert(rex.bindings()[index], message)
    rex.unbind(binding)
    -- A final > can itself be the key. A separator has another key after it.
    assert(not binding.mode and not binding.key:find(">."), message)
    return binding.key
end

local function program_names(list)
    local names = {}
    if list == nil then return names end
    local message = "passthrough must be a list of nonempty program names"
    assert(type(list) == "table", message)
    local count = 0
    for index, name in ipairs(list) do
        assert(type(name) == "string" and name:find("%S"), message)
        names[name] = true
        count = index
    end
    for index in pairs(list) do
        assert(type(index) == "number" and index >= 1 and index <= count and index % 1 == 0, message)
    end
    return names
end

local function passthrough(ctx, names)
    local server = rex
    if ctx.server and ctx.server ~= "" then server = rex.server(ctx.server) end
    local target = { session_id = ctx.session_id, block_id = ctx.block_id }
    local function query(method)
        return server.block.call("com.superlogical.terminal", method, target)
    end

    local process = query("process")
    local fg = process and process.foreground
    if not fg then return false end
    if names[fg.name] then return true end

    if fg.name == "tmux" or fg.name == "tmux: client" then
        -- Clients attached before the hooks loaded can still own the terminal.
        local tty = query("input_mode")
        if tty and tty.canonical == false and tty.signals == false and tty.echo == false then
            return true
        end
    elseif fg.name ~= "ssh" then
        return false
    end

    -- A dropped SSH connection can leave a record from an earlier process.
    local status = query("program_status")
    for _, record in ipairs(status and status.records or {}) do
        local owner = record.owner
        if record.id == "rex-tmux-attachment" and record.app == "tmux"
            and owner and fg.pid and owner.pid == fg.pid and owner.name == fg.name then
            return true
        end
    end
    return false
end

function M.setup(opts)
    assert(not configured, "call rex-tmux.setup only once per configuration")
    if opts == nil then opts = {} end
    assert(type(opts) == "table", "rex-tmux options must be a table")
    for key in pairs(opts) do
        assert(key == "prefix" or key == "force_rex" or key == "passthrough"
            or key == "leader" or key == "rex_leader", "unknown rex-tmux option: " .. tostring(key))
    end
    local function option(name, alias)
        local value, previous = opts[name], opts[alias]
        if value == nil then return previous end
        assert(previous == nil, "cannot set both " .. alias .. " and " .. name)
        return value
    end
    local names = program_names(opts.passthrough)
    local prefix = chord("prefix", option("prefix", "leader"), "ctrl+b")
    local force_rex = chord("force_rex", option("force_rex", "rex_leader"), "ctrl+cmd+b")
    assert(not prefix:find("cmd+", 1, true), "prefix cannot send Command to the terminal")
    assert(not prefix:find("[CapsLock]", 1, true), "prefix cannot send Caps Lock to the terminal")
    assert(prefix ~= force_rex, "prefix and force_rex both bind " .. prefix)

    local literal = { key = prefix }
    rex.action {
        name = "route_tmux_prefix",
        title = "Rex or tmux prefix",
        run = function(ctx)
            if passthrough(ctx, names) then
                rex.client.queue("pane.send_key", literal)
            else
                rex.client.queue("client.mode.enter", mode)
            end
        end,
    }
    rex.bind(prefix, "route_tmux_prefix")
    rex.bind(force_rex, "client.mode.enter", mode)
    rex.mode(mode.name, { exclusive = true })
    rex.bind(M.mode .. prefix, "pane.send_key", literal)

    local function bind(key, action, args)
        if key ~= prefix then rex.bind(M.mode .. key, action, args) end
    end
    bind("c", "client.tab.new")
    bind("n", "client.tab.next")
    bind("p", "client.tab.previous")
    bind(",", "client.tab.rename")
    bind("shift+5", "pane.split.right")
    bind("shift+'", "pane.split.down")
    bind("z", "pane.zoom")
    bind("[", "pane.copy_mode.enter")
    bind("s", "session.switch")
    for _, direction in ipairs({ "left", "right", "up", "down" }) do
        bind(direction, "pane.focus." .. direction)
    end
    for digit = 0, 9 do
        bind(tostring(digit), "client.tab.goto", { index = digit + 1 })
    end
    configured = true
    return M
end

return M
