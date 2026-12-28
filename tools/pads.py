"""For build_mod.py: which names and icons the controller buttons have. CompletionistVI asked once, when the script started: a controller
that was not on yet, or not seen yet, stayed a PlayStation one until the next start, and one that VISE sees was always an Xbox one."""
OLD = "PlayStation names when the controller is not an Xbox one (VISE only sees Xbox ones)."
NEW = "It follows the controller you use."
WORDS = {'de': "Sie richten sich nach dem Controller, den du benutzt.", 'es': "Siguen al mando que usas.",
         'pt': "Eles seguem o controle que você usa.", 'ro': "Se potrivesc cu controllerul pe care îl folosești."}

def main_script(main, once):
    main = once(main, '''        local ok, xbox = pcall(function()
            return (vise.input :: any).pad_connected()
        end)
        want = if ok and xbox == true then "xbox" else "ps"
''', '''        parts.pad_was = parts.pad_family() or parts.pad_was -- without one: as it was
        want = parts.pad_was or "xbox"
''')
    main = once(main, 'local function use_glyphs()\n', '''-- "ps" or "xbox": the controller that is connected now. Nil: VISE sees none.
function parts.pad_family(): string?
    local input: any = vise.input
    local ok, kind, from = pcall(function(): (any, any)
        if input.pad_type == nil then -- an old VISE: it only sees Xbox ones
            return if input.pad_connected() then "xbox" else "none", nil
        end
        return input.pad_type(), input.pad_backend()
    end)
    if not ok or kind == "none" then
        return nil
    end
    -- A kind that is not known, from the game itself: VISE finds Xbox ones before it asks there (its cookbook, "Gamepad").
    return if kind == "dualsense" or kind == "dualshock" or kind == "generic" and from == "gameinput" then "ps" else "xbox"
end
local function use_glyphs()
''')
    main = once(main, '    if not PS5 and not screen.is_open then\n        parts.buttons.device(dt)\n    end\n', '''    if not PS5 and not screen.is_open then
        parts.buttons.device(dt)
    end
    parts.pad_look = (parts.pad_look or 0) + dt
    if parts.pad_look >= 1 and not PS5 and (set.glyphs or "auto") == "auto" then -- a controller can come later, or be another one
        parts.pad_unseen = if parts.pad_was == nil and Input.device() == "pad" then (parts.pad_unseen or 0) + parts.pad_look else 0
        parts.pad_look = 0
        if parts.pad_unseen > 5 then -- it is used, but VISE sees none: not an Xbox one
            parts.pad_was = "ps"
        end
        local was = glyphs_now
        use_glyphs()
        if glyphs_now ~= was then
            log("controller: " .. tostring(glyphs_now) .. " names")
        end
    end
''')
    return once(main, '"' + OLD + '"', '"' + NEW + '"')

def words(text, lang, once):
    line = next(l for l in text.split('\n') if '["' + OLD + '"]' in l); a = line.index('["' + OLD); b = line.index('",', a + len(OLD) + 8) + 2
    return once(text, line, line[:a] + f'["{NEW}"] = "{WORDS[lang]}",' + line[b:])
