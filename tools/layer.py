"""For build_mod.py: the mod's drawings go through leonidacollectibles_layer, so that the mod's add-on can show them where VISE's own layer is off
(frame_gen_compat = auto or safe). If neither draws, the player is told why the old menu is there. Runs on the finished main script."""
BESIDE = "Pictures can't be shown with your current VISE setting. "
NONE = "The full menu and the map cards can't be shown: the mod's add-on is missing or blocked, and VISE's own drawing layer is off. Close the game and start install.bat again. The readme says what to do if an antivirus removes the add-on."
WORDS = {
    'de': "Das volle Menü und die Karten auf der Map können nicht gezeigt werden: Das Add-on der Mod fehlt oder ist blockiert, und VISEs eigene Zeichenebene ist aus. Schließe das Spiel und starte install.bat noch einmal. In der Readme steht, was hilft, wenn ein Virenscanner das Add-on entfernt.",
    'es': "No se pueden mostrar el menú completo ni las tarjetas del mapa: el complemento del mod falta o está bloqueado, y la capa de dibujo de VISE está desactivada. Cierra el juego e inicia install.bat otra vez. El léeme dice qué hacer si un antivirus elimina el complemento.",
    'pt': "O menu completo e os cartões do mapa não podem ser mostrados: o complemento do mod está faltando ou bloqueado, e a camada de desenho do VISE está desligada. Feche o jogo e inicie o install.bat de novo. O leia-me diz o que fazer se um antivírus remover o complemento.",
    'ro': "Meniul complet și cardurile de pe hartă nu pot fi afișate: extensia modului lipsește sau este blocată, iar stratul de desenare al VISE este oprit. Închide jocul și pornește din nou install.bat. Fișierul readme spune ce să faci dacă un antivirus șterge extensia."}

def main_script(main, once):
    main = once(main, 'vise.ui.on_hud(function()\n\tif host.hud ~= nil then\n\t\thost.hud()\n\tend\nend)\n',
                'vise.ui.on_hud(function()\n\tif host.hud ~= nil then\n\t\t(require("leonidacollectibles_layer") :: any).run(host.hud)\n\tend\nend)\n')
    main = once(main, '\thost.hud = (function()\n', '\thost.hud = (function()\n\t\tparts.drawn_once = true\n')
    return once(main, '\tif parts.picture_hint and parts.load.done == true then', '''\tif parts.load.done == true and not parts.drawn_once and not PS5 and parts.no_layer ~= true then
\t\tparts.undrawn = (parts.undrawn or 0) + math.min(dt, 0.1)
\t\tif parts.undrawn > 20 then -- the add-on had its time to answer
\t\t\tparts.no_layer = true
\t\t\tlog("nothing draws the wide menu and the map cards: no add-on, and VISE's layer is off (frame_gen_compat in vise.ini)")
\t\t\tUI.notify(L("''' + NONE + '''"), { title = "Leonida Collectibles" })
\t\tend
\tend
\tif parts.picture_hint and parts.load.done == true then''')

def words(text, lang, once):
    line = next(l for l in text.split('\n') if l.lstrip().startswith('["' + BESIDE))
    return once(text, line, line + f'\n    ["{NONE}"] = "{WORDS[lang]}",')
