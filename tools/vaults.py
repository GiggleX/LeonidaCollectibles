"""For build_mod.py: the vaults as a list of their own. A bank counts for the game without its vault, so its tick says nothing about it.
The game has 8. Seven are known (build_needs.py); the eighth is in one of two banks, so these two are one entry with two places."""
import re
SURE = ('f11a988d', '22c7ce5a', 'b23735cd', 'c55cca6c', '1dcac6d7', '4e0ef11d', 'e9f95df9'); ONE_OF = ('6f955edd', '1566072a')
def data(t):
    rows = {i: (at, name) for i, at, name in re.findall(r'\{ "r-(\w{8})", ([-\d.]+, [-\d.]+, [-\d.]+), "([^"]+)" \}', t.split('{ id = "bank"')[1].split('\n    } }')[0])}
    row = lambda i: f'{{ "vault-{i}", {rows[i][0]}, "{rows[i][1]}{" (not certain)" if i in ONE_OF else ""}"' + (', note = "One of the 8 vaults is here or at the other place. It is not certain which."' if i in ONE_OF else '') + f', marks = {{ {{ "vault", 0x{i}, 0, 1 }} }} }},'
    at = '    { id = "payday", name = '; assert t.count(at) == 1
    return t.replace(at, '    { id = "vault", name = "Vaults", one = "Vault", hint = "Vaults inside the bigger banks.", spots = {\n' + '\n'.join(map(row, SURE + ONE_OF)) + '\n    } },\n' + at)
def main_script(x, once):
    x = once(x, 'local marks = parts.marks[id]\n', 'local marks = parts.marks[id] or s.marks\n')
    x = once(x, 'function parts.mark_value(m: any): number\n', '''function parts.mark_value(m: any): number
    if m[1] == "vault" then -- a flag of the bank: something was taken here (0x80000), and its vault (0x800)
        local ok, flags = pcall(vise.native.call, "MISC::_GET_STATE_FLAGS_OF_CONTENT_LOCATION", "u32->u32", m[2])
        return if ok and type(flags) == "number" and bit32.band(flags, 0x80800) == 0x80800 then 1 else 0
    end
''')
    # The narrow menu and the pages without lists: what had left and right as fixed buttons has the ones of the settings.
    x = once(x, 'elseif cat ~= nil and can_map(cat) and switched("left") then', 'elseif cat ~= nil and can_map(cat) and switched("map") then')
    x = once(x, 'elseif can_map(open_cat) and switched("left") then', 'elseif can_map(open_cat) and switched("map") then')
    x = once(x, 'elseif s ~= nil and switched("right") and (s.code', 'elseif s ~= nil and switched("code") and (s.code')
    x = once(x, 'L("On the map") .. "  " .. L(DPAD.left) .. " " .. L("Remove") else L(DPAD.left) .. " " .. L("Show on map")', 'L("On the map") .. "  " .. Input.name("map") .. ": " .. L("Remove") else Input.name("map") .. ": " .. L("Show on map")')
    x = once(x, 'F("Press %s to show the code.", L(DPAD.right))', 'F("Press %s to show the code.", Input.name("code"))')
    x = once(x, 'set.hint, L(DPAD.right))', 'set.hint, Input.name("code"))')
    x = once(x, 'local DPAD = { left = "Left:", right = "right" } -- arrow keys, or the D-pad\n', '')
    return once(x, 'local by_id: { [string]: any } = {}\n', 'local by_id: { [string]: any } = {}\n;(require("completionist_icons") :: any).vault = (require("completionist_icons") :: any).safe\n')
def lines(x, once): return once(once(x, 'name = "Vaults Hit", same = true, ', 'name = "Vaults Hit", '), 'stat = { "robbedvaultsunique" }, cat = "bank"', 'stat = { "robbedvaultsunique" }, cat = "vault"')
def trophies(x, once): return once(x, 'of = 5, stat = { "robbedvaultsunique" }, cat = "bank"', 'of = 5, stat = { "robbedvaultsunique" }, cat = "vault"')
