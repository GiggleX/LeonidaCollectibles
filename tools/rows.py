"""For build_mod.py, after crowded.py: the places of what is on the map (x, y, z, radius) lie in one buffer for each list. As a table of numbers they took four times the memory."""
def main_script(x, once):
    for a, b in [
        ('at: { number }, ids: { number }, cat: any, spots', 'at: buffer, ids: { number }, cat: any, spots'),
        ('\tfor i = 1, #s.at, 4 do\n\t\tlocal p = ((s.ahead or s.spots or {}) :: any)[(i + 3) // 4]\n', '\tfor i = 1, buffer.len(s.at) // 16 do\n\t\tlocal p = ((s.ahead or s.spots or {}) :: any)[i]\n'),
        ('s.at[i], s.at[i + 1], s.at[i + 2], s.at[i + 3], p)', 'buffer.readf32(s.at, i * 16 - 16), buffer.readf32(s.at, i * 16 - 12), buffer.readf32(s.at, i * 16 - 8), buffer.readf32(s.at, i * 16 - 4), p)'),
        ('x, y = s.at[i * 4 - 3], s.at[i * 4 - 2]', 'x, y = buffer.readf32(s.at, i * 16 - 16), buffer.readf32(s.at, i * 16 - 12)'),
        ('local function shade(key: string, name: string, at: { number }, cat: any, spots: { Spot }?, all: boolean?, ahead: { Spot }?): Shade?\n',
         'local function shade(key: string, name: string, places: { number }, cat: any, spots: { Spot }?, all: boolean?, ahead: { Spot }?): Shade?\n'),
        ('\tat = parts.pack.list(at)\n', '\tplaces = parts.pack.list(places)\n\tlocal at = buffer.create(#places // 4 * 16)\n\tfor k = 1, #places // 4 * 4 do\n\t\tbuffer.writef32(at, k * 4 - 4, places[k])\n\tend\n'),
        ('\tlocal n = #at / 4\n\tfor _, o in ipairs(shades) do\n\t\tn += #o.at / 4\n\tend\n\tFIT.more(#at / 4, all == true)\n', '\tFIT.more(#places // 4, all == true)\n'),
        ('going on the map, %d", key, #at / 4)', 'going on the map, %d", key, #places // 4)'),
        ('areas on the map", key, #s.ids, #at / 4)', 'areas on the map", key, #s.ids, #places // 4)'),
        ('if #s.at > 0 and (first', 'if buffer.len(s.at) > 0 and (first'),
        ('and #s.at == #s.spots * 4 then', 'and buffer.len(s.at) == #s.spots * 16 then'),
        ('\t\t\t\t\tfor _ = 1, 4 do\n\t\t\t\t\t\ttable.remove(s.at, i * 4 - 3)\n\t\t\t\t\tend\n', '\t\t\t\t\tlocal rest = buffer.create(buffer.len(s.at) - 16)\n\t\t\t\t\tbuffer.copy(rest, 0, s.at, 0, i * 16 - 16)\n\t\t\t\t\tbuffer.copy(rest, i * 16 - 16, s.at, i * 16)\n\t\t\t\t\ts.at = rest\n'),
    ]:
        x = once(x, a, b)
    return x
