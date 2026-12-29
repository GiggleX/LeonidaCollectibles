-- Put behind completionist_layer.luau by layer_run.sh. HOME: nothing shows. END: the card moves. F5: a large menu.
local start, asked, last = vise.perf.now_ms(), {}, vise.perf.now_ms()
local function told(file, ok)
    if ok and not asked[file] then asked[file] = true; vise.log("picture ready: " .. file) end
end
vise.ui.on_hud(function()
    local ui = vise.ui
    ui.draw_rect(600, 20, 300, 60, 1, 0, 0, 1) -- another mod: must not show
    ui.draw_text_px(610, 30, "ANOTHER MOD", 30, 1, 1, 1, 1, 0, 0)
    layer.run(function()
        local now = vise.perf.now_ms()
        if layer.own and now - last > 400 then vise.log("not asked for " .. now - last .. " ms") end
        last = now
        if vise.input.is_down("HOME") then return end
        local w, h = ui.viewport_size()
        local big = vise.input.is_down("F5")
        local x, y = 40, 60
        if vise.input.is_down("END") then x = 40 + (vise.perf.now_ms() - start) / 10 % 500 end
        local cw, ch = big and w - 80 or 420, big and h - 100 or 330
        ui.draw_rect(x, y, cw, ch, 0.05, 0.06, 0.09, 0.93, 12)
        ui.draw_rect_outline(x, y, cw, ch, 0.95, 0.55, 0.75, 1, 12, 2)
        ui.draw_rect_gradient(x + 12, y + 12, cw - 24, 6, 0.95, 0.5, 0.75, 1, 1, 0.7, 0.3, 1, 0)
        ui.push_clip_rect(x, y + 20, cw, 130)
        told("jpg", layer.image("test/photo one.jpg", x + 12, y + 26, 200, 160)) -- the lower part is cut off
        ui.pop_clip_rect()
        told("png", layer.image("test/sign.png", x + 230, y + 26, 100, 100))
        told("icons", layer.image("lib/completionist_art.png", x + 12, y + 160, 2048, 140, 1, 0.7, 0.2, 0.01))
        ui.push_clip_rect(x + 12, y + 160, 390, 60)
        layer.image("lib/completionist_art.png", x + 12, y + 160, 1024, 70, 1, 0.7, 0.2, 1)
        ui.pop_clip_rect()
        layer.image("lib/completionist_art.png", x + 230, y + 130, 205, 14, vise.input.is_down("END") and vise.perf.now_ms() / 3000 % 1 or 0.3, 1, 0.5, 1)
        told("missing", layer.image("test/missing.png", x, y, 10, 10))
        told("outside", layer.image("../secret.png", x, y, 10, 10))
        ui.draw_text_px(x + 14, y + 230, "Leonida Collectibles äöü", 28, 1, 1, 1, 1, 2, 0)
        ui.draw_text_px(x + cw - 14, y + 266, "right", 22, 0.7, 0.8, 1, 1, 0, 2)
        ui.draw_line(x + 14, y + 300, x + cw - 14, y + 300, 0.6, 0.6, 0.6, 1, 2)
    end)
end)
