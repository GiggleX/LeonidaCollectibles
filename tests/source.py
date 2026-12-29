"""The main script as one text, for the tests that look for a part of it: tools/split.py puts its menu into a file of its own."""
import re
def whole(folder):
    main = (folder / 'leonidacollectibles.luau').read_text(encoding='utf-8'); part = (folder / 'lib/leonidacollectibles_menu.luau').read_text(encoding='utf-8')
    body = part[part.index('return function(share: any)\n') + 28:part.rindex('end\n')]
    call = ';(require("leonidacollectibles_menu") :: any)(share) -- The menu\n'; assert main.count(call) == 1
    text = main.replace(call, body)
    text = re.sub(r'(?m)^(local .* = share\..*|share\.\w+(, share\.\w+)* = \w+(, \w+)*)$\n', lambda m: m[0] if re.search(r'= (nil|true|false|\d)', m[0]) else '', text)
    return re.sub(r'\bshare\.(\w)', r'\1', text)
