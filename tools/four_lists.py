"""Kirk's effigies: any three finish the search, and the game only records the search as a whole. Ranges and gyms without anything to win are left out of the counts in the log."""
def main_script(x, once):
    for a, b in [
        ('\tif cat.proved or cat.items or', '\tif cat.id == "kirk" then\n\t\tcat.quest = { place = 0xD5836920 } -- ft_css_mmges: his search, done\n\tend\n\tif cat.quest ~= nil or cat.proved or cat.items or'),
        ('\telseif cat.counter ~= nil then\n\t\tsync_counter(cat)\n\tend\n\tcat.waiting = nil', '\telseif cat.counter ~= nil then\n\t\tsync_counter(cat)\n\telseif cat.quest ~= nil then\n\t\tcat.over = parts.has_item(cat.quest, nil)\n\tend\n\tcat.waiting = nil'),
        ('\t\tn, of = cat.found, cat.total\n', '\t\tn, of = cat.found, cat.total\n\t\tif cat.quest ~= nil then -- three are enough, and which ones the game does not say\n\t\t\tof = l.of\n\t\t\tn = if cat.over then of else math.min(n, of)\n\t\tend\n'),
        ('\t\tlocal own, all, hand = "-", 0, 0\n', '\t\tlocal own, all, hand, of = "-", 0, 0, 0\n'),
        ('\t\t\tall += if found[s.id] then 1 else 0\n\t\t\thand += if ticked[s.id] then 1 else 0\n', '\t\t\tif parts.linked.loose[s.id] == nil then -- nothing to win there\n\t\t\t\tof += 1\n\t\t\t\tall += if found[s.id] then 1 else 0\n\t\t\t\thand += if ticked[s.id] then 1 else 0\n\t\t\tend\n'),
        ('cat.id, all, #cat.spots, hand,', 'cat.id, all, of, hand,'),
    ]:
        x = once(x, a, b)
    return x
