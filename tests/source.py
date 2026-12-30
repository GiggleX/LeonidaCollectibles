"""The main script as one text, for the tests that look for a part of it: tools/split.py puts its menu into a file of its own."""
import re
def whole(folder):
    main = (folder / 'leonidacollectibles.luau').read_text(encoding='utf-8'); part = (folder / 'lib/leonidacollectibles_menu.luau').read_text(encoding='utf-8')
    body = part[part.index('once[1] = function(share: any)\n') + 31:part.rindex('end\n')]
    a = main.index('do -- The menu: it only runs once'); b = main.index('\trun(share)\nend\n', a) + 16; call = main[a:b]
    text = main.replace(call, body)
    text = re.sub(r'(?m)^(local .* = share\..*|share\.\w+(, share\.\w+)* = \w+(, \w+)*)$\n', lambda m: m[0] if re.search(r'= (nil|true|false|\d)', m[0]) else '', text)
    return re.sub(r'\bshare\.(\w)', r'\1', text)
