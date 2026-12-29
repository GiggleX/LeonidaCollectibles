"""Luau gives the top of a file 200 registers, and leonidacollectibles.luau had used them all: these locals become fields of its table `parts`."""
import re

NAMES = """PROBE VISE_NAME CAR_READ CAR_BLOCK FOOT_BLOCK VEHICLE_BUTTONS GAME_BUTTONS LINE_ICONS PAGE_ICONS FILTERS
imports drive_check since_switch told_own page_top""".split()
SKIP = re.compile(r'''--\[(=*)\[.*?\]\1\]|--[^\n]*|"(?:[^"\\\n]|\\.)*"|'(?:[^'\\\n]|\\.)*\'|`(?:[^`\\]|\\.)*`|[A-Za-z_]\w*''', re.S)


def fewer(text):
    for name in NAMES:
        found = re.findall(rf'^local {name}\b(?:: [^=\n]+(?:\]: [^=\n]+)?)? = ', text, re.M)
        assert len(found) == 1, (name, found)
        assert len(re.findall(rf'\blocal (?:function )?[\w, ]*\b{name}\b', text)) == 1, name   # no other local of that name
        assert text.index(found[0]) > text.index('local parts: any = '), name
        text = text.replace(found[0], f'{name} = ')

    def put(m):
        at = m.start()
        return f'parts.{m[0]}' if m[0] in NAMES and text[at - 1] not in '.:' else m[0]
    return SKIP.sub(put, text)
