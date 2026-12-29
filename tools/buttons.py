"""For build_mod.py: joins leonidacollectibles_buttons: one press is one step, and the game gets no button of the open menu."""
def main_script(x, once):
    def put(a, b):
        nonlocal x
        x = once(x, a, b)
    put('wide = require("leonidacollectibles_wide"),', 'wide = require("leonidacollectibles_wide"), buttons = require("leonidacollectibles_buttons"),')
    put('    parts.menu_keys = MENU_KEYS\n', '''    parts.menu_keys = MENU_KEYS
    parts.buttons.use({ busy = UI.busy, Input = Input, call = vise.native.call, log = log, foot = FOOT_BLOCK, car = CAR_BLOCK, read = CAR_READ, wide = parts.wide_block, probe = PROBE })
''')
    put('        poll(dt)\n        if since < 0.3', '        parts.buttons.typing = since < 0.3\n        parts.buttons.poll(poll, dt)\n        if since < 0.3')
    put('        if PS5 then\n            for action, read in pairs(table.clone(readers)) do', '''        if not PS5 then
            parts.buttons.gate(readers, function(action: string): string?
                local ids = parts.binds.menu[action]
                return if ids ~= nil then parts.binds.live[ids[2]] else nil
            end)
        end
        if PS5 then
            for action, read in pairs(table.clone(readers)) do''')
    put('            if driving then -- R3 reaches the game as "look behind" there', '''            if driving and not parts.buttons.sees then -- R3 reaches the game as "look behind" there''')
    put('            block_list(if driving then CAR_BLOCK else FOOT_BLOCK)\n            if parts.wide.on() then\n                block_list(parts.wide_block)\n', '''            if PS5 then
                block_list(if driving then CAR_BLOCK else FOOT_BLOCK)
            else
                parts.buttons.block() -- all of them, in every group
            end
            if parts.wide.on() then
                if PS5 then
                    block_list(parts.wide_block)
                end
''')
    put('    local state: { [string]: boolean } = {} -- each button is read once\n', '''    local state: { [string]: boolean } = {} -- each button is read once
    if not PS5 then
        parts.buttons.after(UI.busy(), parts.menu_keys)
    end
''')
    put('    -- D-pad up is also the game\'s phone button:', '''    if parts.buttons.sees and state[PADS[set.pad][1]] and not screen.is_open then
        parts.buttons.block_cross()
    end
    -- D-pad up is also the game's phone button:''')
    put('    UI.tick(dt)\n', '''    if not PS5 and not screen.is_open then
        parts.buttons.device(dt)
    end
    UI.tick(dt)
''')
    put('end, button = function(x: number, y: number, h: number, k: number): number\n', '''end, any_key = parts.buttons.any_key, button = function(x: number, y: number, h: number, k: number): number
''')
    return x
