--!nonstrict
-- Where the mod's drawings go. VISE has a drawing layer of its own; with frame_gen_compat = auto or safe it is often off, and
-- then the mod's add-on shows them in a window over the game. The rest of the mod draws as always and does not need to know which.
-- Added for Leonida Collectibles. PROTOCOL.md of the add-on says what the two tell each other.
local layer = { own = false, mine = false } -- own: the add-on draws in this pass; mine: it drew last

local HERE = 7001 -- the add-on's answer to a question that VISE takes for a text to measure
local AGAIN = 500 -- ms: so long after the add-on's last pass, nobody else gets a drawing
local seen = -1e9
local has, draw, n = {}, {}, 0 -- the orders for each picture, kept so that no new text is made on every frame

local function order(text, x, y, r, g, b, a)
    vise.ui.draw_text_px(x, y, text, 10, r, g, b, a, 0, 0)
end

-- Around everything that is done in vise.ui.on_hud. With VISE Menu installed VISE asks twice, once for its window and once for
-- ours: only ours counts then, and the other pass does nothing at all.
function layer.run(what)
    local ui, now = vise.ui, vise.perf.now_ms()
    layer.own = ui.measure_text_px ~= nil and ui.measure_text_px("@leonida_layer", 10, 0) == HERE
    if layer.own then
        seen, layer.mine = now, true
        order("@leonida_begin", 0, 0, 1, 1, 1, 1)
        what()
        order("@leonida_end", 0, 0, 1, 1, 1, 1)
    elseif now - seen > AGAIN then
        layer.mine = false
        what()
    end
end

-- Like vise.ui.draw_image, with the same answers: true once the picture is there.
function layer.image(file, x, y, w, h, r, g, b, a)
    if not layer.own then
        return vise.ui.draw_image(file, x, y, w, h, r, g, b, a)
    end
    if has[file] == nil then
        if n >= 64 then
            has, draw, n = {}, {}, 0
        end
        has[file], draw[file], n = "@leonida_have|" .. file, "@leonida_image|" .. file, n + 1
    end
    if vise.ui.measure_text_px(has[file], 10, 0) ~= HERE then
        return false
    end
    order("@leonida_size", w, h, 1, 1, 1, 1)
    order(draw[file], x, y, r or 1, g or 1, b or 1, a or 1)
    return true
end

return layer
