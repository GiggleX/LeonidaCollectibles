"""Writes tables.hpp for extract.cpp from the tables in pictures.cs, so that they exist only once. usage: make_tables.py <pictures.cs> <tables.hpp>"""
import re, sys
from pathlib import Path
src = Path(sys.argv[1]).read_text(encoding='utf-8')
kind = {'ushort': 'uint16_t', 'uint': 'uint32_t', 'byte': 'uint8_t'}
out = ['// Made by make_tables.py from installer/pictures.cs, which says where the tables come from and under which licences. Do not edit.', '#pragma once', '#include <cstdint>']
found = re.findall(r'static readonly (ushort|uint|byte)\[\] (\w+) = \{(.*?)\};', src, re.S)
for t, name, body in found: out.append(f'static const {kind[t]} {name}[] = {{{re.sub(r"\s+", "", body)}}};')
texts = re.findall(r'const string (\w+) =\s*(.*?);', src, re.S)
for name, body in texts: out.append(f'static const char {name}[] = "{"".join(re.findall(chr(34) + "(.*?)" + chr(34), body))}";')
names = {n for _, n, _ in found} | {n for n, _ in texts}
need = set('KBase KFreq KRf KRs KRn Control Dict Anchor2 Anchor3A Anchor3B Part2 Part3 Quads1 Window1 History1'.split())
assert need <= names, need - names
Path(sys.argv[2]).write_text('\n'.join(out) + '\n', encoding='utf-8', newline='\n')
