--!nonstrict
-- What the mod needs of a menu library, and nothing else: which menu has the controls, the game's controls while one is open, the game's
-- notices, things drawn on the screen all the time, and typing. VISE's ui_kit does this and much more, for 600 KB that the lists need.
-- Its small input file is used as it is. Its drawing (with a font of its own) is only loaded when something is drawn straight into the game:
-- the warning that the menu can't be shown, and the progress box. The menu and the cards draw on the mod's own layer.
-- After ui_kit, ui_kit_game, ui_kit_world and ui_kit_extras of VISE (MIT, see licenses).

if vise.platform == "ps5" then
    return require("ui_kit")
end
local Input = require("ui_kit_input")

local UI = { input = Input, hooks = { player_pos = nil, notice = nil } }

local function log(text)
    pcall(vise.log, "leonidacollectibles: ui: " .. text)
end

-- Some names are not in the game's own table while it runs; the numbers always work.
local HASH = {
    ["PAD::IS_CONTROL_PRESSED"] = "0x6A8DA5B50C5DE432",
    ["PAD::DISABLE_CONTROL_ACTION"] = "0xF863094301664992",
    ["PLAYER::PLAYER_PED_ID"] = "0x6471F11FF69D8A77",
    ["ENTITY::GET_ENTITY_COORDS"] = "0x6C660BB25792A0F9",
    ["GRAPHICS::GET_ACTUAL_SCREEN_RESOLUTION"] = "0xB7AE79EB148BBA50",
}
local function call(name, sig, ...)
    return vise.native.call(HASH[name] or name, sig, ...)
end

-- Drawing straight into the game --------------------------------------------------

local kit, kit_failed = nil, false
local screen_in, blocked = 0, false
local font = { look_asked = -math.huge } -- leonidacollectibles_free: math.huge while nobody may ask for the game's font

local function measure_screen()
    local bw, bh = buffer.create(8), buffer.create(8)
    if pcall(call, "GRAPHICS::GET_ACTUAL_SCREEN_RESOLUTION", "buf,buf->", bw, bh) then
        local w, h = buffer.readi32(bw, 0), buffer.readi32(bh, 0)
        if w >= 320 and h >= 200 and w <= 16384 and h <= 16384 then
            kit.set_screen(w, h)
        end
    end
end
local function hold_font()
    if font.look_asked == math.huge then
        kit.state.look_asked, blocked = math.huge, true
    elseif blocked then
        kit.state.look_asked, blocked = -math.huge, false
    end
end
local function load_kit()
    if kit == nil and not kit_failed then
        local ok, got = pcall(require, "ui_kit_draw")
        if ok and type(got) == "table" then
            kit = got
            hold_font()
            measure_screen()
            kit.begin_frame(0) -- in the middle of a tick: this frame already shows it
            log("VISE's drawing is loaded")
        else
            kit_failed = true
            log("VISE's drawing can't be loaded: " .. tostring(got))
        end
    end
    return kit
end
local draw = { native_call = call, state = font }
function draw.font_source()
    return if kit ~= nil then kit.font_source() else "mod's own"
end
UI.draw = setmetatable(draw, { __index = function(_, name)
    local k = load_kit()
    return if k ~= nil then k[name] else nil
end })
-- VISE takes such a callback only while the script loads; the kit is loaded later, and may need it to draw where the game's own drawing is not there.
if vise.ui ~= nil and vise.ui.on_hud ~= nil then
    pcall(vise.ui.on_hud, function()
        local ui = vise.ui
        for _, p in ipairs(if kit ~= nil and kit.state.overlay ~= nil then kit.state.overlay else {}) do
            if p[1] == "rect" then
                ui.draw_rect(p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9], p[10])
            elseif p[1] == "text" then
                ui.draw_text(p[2], p[3], p[4], p[5], p[6], p[7], p[8])
            elseif p[1] == "atlas" and ui.draw_game_atlas then
                ui.draw_game_atlas(p[2], p[3], p[4], p[5], p[10], p[11], p[12], p[13], p[6], p[7], p[8], p[9])
            end
        end
    end)
end

-- VISE gives its own layer the game's font when a script asks for it, so somebody has to ask, once a second until it is there.
local font_in, font_there, generation = 0, false, nil
local function ask_font(dt)
    local g = vise.gameui
    if g == nil or g.game_atlas == nil or font.look_asked == math.huge then
        return
    end
    font_in = font_in - dt
    if font_in > 0 then
        return
    end
    font_in = 1
    if g.generation ~= nil then
        local ok, now = pcall(g.generation)
        if ok and type(now) == "number" and now ~= generation then
            generation, font_there = now, false
        end
    end
    if not font_there then
        local ok, got = pcall(g.game_atlas)
        font_there = ok and type(got) == "table"
        if font_there then
            log("the game's font is there")
        end
    end
end

-- The game's controls ----------------------------------------------------------------

-- Each menu action is read from three of the game's action families (its menu, script pad, front end): any controller the game reads works.
local READ = {
    up = { 0x911CB09E, 0x0DC15ADD, 0x6319DB71 }, down = { 0x4403F97F, 0xB1DA5574, 0x05CA7C52 },
    left = { 0xAD7FCC5B, 0x1AF81D9E, 0xA65EBAB4 }, right = { 0x65F9EC5B, 0x82A9B758, 0xDEB34313 },
    accept = { 0x43DBF61F, 0x37933367, 0xC7B5340A }, back = { 0x308588E6, 0x22A3B800, 0x156F7119 },
    alt = { 0xFBD7B3E6, 0xA4DB0458, 0x6DB8C62F }, extra = { 0xD596CFB0, 0x771D6E13, 0x7C0162C0 },
    tab_left = { 0xCBD5B26E, 0xE624C062, 0xE885EF16 }, tab_right = { 0x110AD1D2, 0x91E9231C, 0x17BEC168 },
}
local RAW = { DPAD_UP = "up", DPAD_DOWN = "down", DPAD_LEFT = "left", DPAD_RIGHT = "right", A = "accept", B = "back", X = "alt", Y = "extra",
    LB = "tab_left", RB = "tab_right" }
-- What the game must not do while a menu is open, in this order: phone, radar, character wheel, multiplayer info, HUD, headlight, wheel menu,
-- jump, sprint, enter, attack, aim, melee, reload, cover, duck, dive, talk, context (2), draw weapon, special ability, next and previous weapon,
-- next camera, look behind, lock-on (4), interact (2), leave vehicle, horn, handbrake, radio (2), vehicle weapon, move (2).
local BLOCK = { 0x4CF871D0, 0x0F39B3D4, 0x972F8D1E, 0xE8342FF2, 0x580C4473, 0xF1301666, 0xAC4BD4F1, 0xD9D0E1C0, 0x8FFC75D6, 0xCEFD9220,
    0x07CE1E61, 0xF84FA74F, 0xB2F377E8, 0xE30CD707, 0xDE794E3E, 0xDB096B85, 0x06052D11, 0x7DCA9C75, 0xB73BCA77, 0xF19BE385, 0x9469BE68,
    0xCEE12B50, 0xD0842EDF, 0xF78D7337, 0x7F8D09B8, 0x9959A6F0, 0xF8982F00, 0xF63A17F9, 0x26A18F47, 0x09A92B8B, 0xF6BB7378, 0x424BD2D2,
    0xFEFAB9B4, 0x63A0D258, 0x65D24C98, 0x22E0F7E7, 0x9785CE13, 0x889A626F, 0x4D8FB4C1, 0xFDA83190 }
local cache = {} -- read once a tick
local function pressed(hash)
    local v = cache[hash]
    if v == nil then
        local ok, on = pcall(call, "PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, hash)
        v = ok and on == true
        cache[hash] = v
    end
    return v
end
local hooked = false
local function hook_game() -- once the game answers
    if hooked or not vise.native.available() then
        return
    end
    hooked = true
    local held = {}
    for action, list in pairs(READ) do
        held[action] = function()
            return pressed(list[1]) or pressed(list[2]) or pressed(list[3])
        end
    end
    for button, action in pairs(RAW) do
        held["raw:" .. button] = held[action]
    end
    Input.use_game_controls(held, function()
        for _, hash in ipairs(BLOCK) do
            pcall(call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, hash, false)
        end
    end)
    UI.hooks.player_pos = function()
        local ok, ped = pcall(call, "PLAYER::PLAYER_PED_ID", "->h")
        if not ok or ped == nil then
            return nil, nil, nil
        end
        local ok2, x, y, z = pcall(call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        if not ok2 or type(x) ~= "number" then
            return nil, nil, nil
        end
        return x, y, z
    end
end

-- Which menu has the controls ----------------------------------------------------------

-- Every script with VISE's kit says on the event bus when it opens a menu, and the others close theirs: the newest has the controls. We do too.
local FOCUS, MODS = "vise.ui_kit.focus", "vise.ui_kit.mods"
local OWNER = tostring({})
local stack, yield, closing_all = {}, false, false
local mods = {} -- owner|name -> the name: the mods on the kit's shared list
pcall(vise.events.on, FOCUS, function(p)
    if type(p) == "table" and p.owner ~= OWNER then
        yield = true
    end
end)
pcall(vise.events.on, MODS, function(p)
    if type(p) ~= "table" or type(p.owner) ~= "string" then
        return
    end
    if p.kind == "add" and type(p.name) == "string" then
        mods[p.owner .. "|" .. p.name] = p.name
    elseif p.kind == "bye" then
        for key in pairs(table.clone(mods)) do
            if string.sub(key, 1, #p.owner + 1) == p.owner .. "|" then
                mods[key] = nil
            end
        end
    end
end)
function UI.mods()
    local names = {}
    for _, name in pairs(mods) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

function UI.focus(f)
    Input.settle() -- it must not see the press that opened it
    if #stack == 0 then
        yield = false
        if not closing_all then
            local ok, why = pcall(vise.events.emit, FOCUS, { owner = OWNER })
            if not ok then
                log("the other menus were not told: " .. tostring(why))
            end
        end
    end
    local i = table.find(stack, f)
    if i ~= nil then
        table.remove(stack, i)
    end
    table.insert(stack, f)
    if f._opened then
        f:_opened()
    end
end
function UI.unfocus(f)
    local i = table.find(stack, f)
    if i ~= nil then
        table.remove(stack, i)
        if f._closed then
            f:_closed()
        end
    end
end
function UI.busy()
    return #stack > 0
end
function UI.is_open(f)
    return table.find(stack, f) ~= nil
end
function UI.toggle_open(f)
    if UI.is_open(f) then
        UI.unfocus(f)
    else
        UI.focus(f)
    end
end
function UI.close_all()
    closing_all = true
    while #stack > 0 do
        UI.unfocus(stack[#stack])
    end
    closing_all = false
end

-- Notices and what is always on the screen ----------------------------------------------

local refused = {}
function UI.notify(text, opts)
    local o, g = opts or {}, vise.gameui
    local kind = o.kind or (if o.title ~= nil then "card" else "tip")
    local ok, id, why = false, nil, "game ui bridge unavailable"
    if UI.hooks.notice ~= nil then
        id, why = UI.hooks.notice(kind, tostring(o.title or ""), tostring(text), o.picture, o.seconds)
    elseif g ~= nil and g.notice ~= nil then
        ok, id, why = pcall(g.notice, kind, tostring(o.title or ""), tostring(text), o.picture, o.seconds)
        if not ok then
            id, why = false, tostring(id)
        end
    end
    if not id and not refused[tostring(why)] then
        refused[tostring(why)] = true
        log("the game's notice refused: " .. tostring(why))
    end
    return id, why
end

local huds = {}
function UI.hud(fn)
    table.insert(huds, { fn = fn, on = true })
end

-- Typing: the keys of a real keyboard, or letters picked with a controller. The menu draws it (leonidacollectibles_wide).
local LETTERS = { "1234567890", "qwertyuiop", "asdfghjkl'", "zxcvbnm,.-" }
local SPECIAL = { { "shift", "Shift", 2 }, { "space", "Space", 4 }, { "delete", "Delete", 2 }, { "done", "Done", 2 } }
local TYPED = { SPACE = " ", MINUS = "-", PERIOD = ".", COMMA = ",", APOSTROPHE = "'" }
local TYPE_KEYS = { "SPACE", "BACK", "RETURN", "ESCAPE", "MINUS", "PERIOD", "COMMA", "APOSTROPHE" }
for c in string.gmatch("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789", ".") do
    table.insert(TYPE_KEYS, c)
end
local function down(key)
    local ok, on = pcall(vise.input.is_down, key)
    return ok and on == true
end

function UI.keyboard(o)
    local kb = { title = o.title, value = tostring(o.value or ""), max = o.max or 24, on_done = o.on_done, on_cancel = o.on_cancel,
        shift = false, quiet = 0, t = 0, row = 2, col = 1, rows = {} }
    for _, letters in ipairs(LETTERS) do
        local row = {}
        for ch in string.gmatch(letters, ".") do
            table.insert(row, { id = ch, text = ch, u = 1, u0 = #row })
        end
        table.insert(kb.rows, row)
    end
    local last, u0 = {}, 0
    for _, s in ipairs(SPECIAL) do
        table.insert(last, { id = s[1], text = s[2], u = s[3], u0 = u0 })
        u0 = u0 + s[3]
    end
    table.insert(kb.rows, last)

    function kb.type(self, text)
        for ch in string.gmatch(text, ".") do
            if #self.value >= self.max then
                return
            end
            if string.match(ch, "%a") then
                if self.shift or self.value == "" or string.sub(self.value, -1) == " " then
                    ch = string.upper(ch)
                end
                self.shift = false
            end
            self.value = self.value .. ch
        end
    end
    function kb.delete(self)
        self.value = string.sub(self.value, 1, -2)
    end
    local function tell(fn, ...)
        if fn ~= nil then
            local ok, why = pcall(fn, ...)
            if not ok then
                log("the keyboard: " .. tostring(why))
            end
        end
        return false
    end
    local function press(self, id)
        if id == "shift" then
            self.shift = not self.shift
        elseif id == "space" then
            self:type(" ")
        elseif id == "delete" then
            self:delete()
        elseif id == "done" then
            return tell(self.on_done, self.value)
        else
            self:type(id)
        end
        return true
    end
    local function move_row(self, d)
        local key = self.rows[self.row][self.col]
        local mid = key.u0 + key.u / 2
        self.row = (self.row - 1 + d) % #self.rows + 1
        local row = self.rows[self.row]
        self.col = #row
        for i, k in ipairs(row) do
            if mid < k.u0 + k.u then
                self.col = i
                break
            end
        end
    end
    -- True as long as it goes on. A key that is held as it opens counts only once it was let go.
    function kb.update(self, dt)
        self.t = self.t + dt
        if self.held_at_open == nil then
            self.held_at_open = {}
            for _, k in ipairs(TYPE_KEYS) do
                self.held_at_open[k] = down(k) or nil
            end
        end
        for _, k in ipairs(TYPE_KEYS) do
            local on = down(k)
            if on then
                self.quiet = 0.3 -- Enter, Backspace, Space and F are menu buttons too: those rest a moment
            end
            if self.held_at_open[k] then
                self.held_at_open[k] = on or nil
            else
                local ok, hit = pcall(vise.input.just_pressed, k)
                if ok and hit == true then
                    if k == "RETURN" then
                        return tell(self.on_done, self.value)
                    elseif k == "ESCAPE" then
                        return tell(self.on_cancel)
                    elseif k == "BACK" then
                        self:delete()
                    elseif TYPED[k] ~= nil then
                        self:type(TYPED[k])
                    else
                        self.shift = self.shift or down("SHIFT")
                        self:type(string.lower(k))
                    end
                end
            end
        end
        if self.quiet > 0 then
            self.quiet = self.quiet - dt
            return true
        end
        local row = self.rows[self.row]
        if Input.pressed("left") then
            self.col = (self.col - 2) % #row + 1
        elseif Input.pressed("right") then
            self.col = self.col % #row + 1
        elseif Input.pressed("up") then
            move_row(self, -1)
        elseif Input.pressed("down") then
            move_row(self, 1)
        elseif Input.pressed("accept") then
            return press(self, row[self.col].id)
        elseif Input.pressed("alt") then
            self:delete()
        elseif Input.pressed("extra") or Input.pressed("sort") then
            return tell(self.on_done, self.value)
        elseif Input.pressed("back") then
            return tell(self.on_cancel)
        end
        return true
    end
    return kb
end

-- The tick --------------------------------------------------------------------------------

local MENU = { "accept", "back", "alt", "extra", "up", "down", "left", "right", "tab_left", "tab_right" }
local function any_held()
    for _, a in ipairs(MENU) do
        if Input.held(a) then
            return true
        end
    end
    return false
end
local blocking = false -- the menu is closed, but the button that closed it is still held: the game must not see it

function UI.tick(dt)
    local d = math.clamp(dt or (1 / 30), 0, 0.25)
    hook_game()
    table.clear(cache)
    ask_font(d)
    if kit ~= nil then
        screen_in = screen_in - d
        if screen_in <= 0 then
            screen_in = 2
            measure_screen()
        end
        hold_font()
        kit.begin_frame(d)
    end
    if yield then
        yield = false
        UI.close_all()
    end
    if #stack > 0 or blocking then
        Input.poll(d)
    end
    for _, h in ipairs(huds) do
        if h.on then
            local ok, why = pcall(h.fn, d)
            if not ok then
                log("on the screen: " .. tostring(why))
                h.on = false
            end
        end
    end
    local top = stack[#stack]
    if top ~= nil or blocking then
        Input.block_game()
    end
    if top ~= nil then
        local ok, keep = pcall(top.update, top, d)
        if not ok then
            log("update failed: " .. tostring(keep))
            keep = false
        end
        if not keep then
            UI.unfocus(top)
        end
    end
    blocking = #stack > 0 or (blocking and any_held())
    for i, f in ipairs(stack) do
        local ok, why = pcall(f.draw, f, i == #stack)
        if not ok then
            log("draw failed: " .. tostring(why))
        end
        if kit ~= nil then
            kit.set_alpha(1)
            kit.clip(nil)
        end
    end
    if kit ~= nil then
        kit.end_frame()
    end
end

return UI
