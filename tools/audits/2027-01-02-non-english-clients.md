# Clients in other languages (GitHub issue 8), 2027-01-02

The guide data is written with English names and the code compared them with what the client says. On a
client in another language nothing matched: professions looked unlearned, recipes, prices, talents, flight
points and macros were missed.

## What was done
- `Names.lua` translates at the edge (client to English on the way in, English to client on the way out),
  by the IDs in the generated `NameData.lua`. English clients skip all of it.
- Professions are read by skill line ID; recipes, items, talents, zones, instances by ID; flight points by
  node ID, else from the two place names; chat and tooltip lines through the client's own format strings.
- Macros get localized spell names, ranks, weapon kinds and channelled spells. Items go by `item:ID`. A body
  over 255 characters loses, in order, the tooltip's spell, the trinket lines, the last line.
- Macros an older Codex wrote in English count as ours and are replaced.
- Cyrillic, Chinese and Korean names are no longer blanked by `Q.plain`.
- A `/castsequence` in such an alphabet gets its new text from the spaces after commas (no capitals to change).

## Not covered
- The Codex's own text stays English.
- Holidays with floating dates: other languages go by fixed dates, else "See the calendar".
- Creatures without a known ID: the target button uses the quest log's words, or doesn't show.
- Camp, buff and some gathering moments of the Journey that are told from English aura names.
- The Item Book is searched in English.
- Old saved records (zones, flights, prices) made before this under local names stay under those names.

## Not verified in game
No client in another language was at hand: everything above ran on a simulated one. Worth asking a
player: professions, the crafting card, one macro over 255 bytes in Cyrillic (the limit is taken as
characters), a flight map, an auction search.
