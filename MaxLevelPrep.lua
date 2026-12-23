-- A read-only prep guide, available with or without the leveling route. Quest milestones use the same live log
-- as the route. Steps the client can't verify can be checked by the player.
local _, ns = ...
local Q, C = ns.quests, ns.C

-- Onyxia prerequisites follow Blizzard's Forever raid overview (news/24303009).
-- Raid tasks follow the raid guides (QuestRaidData.lua, tools/audits/2026-12-23-endgame-raids.md).
-- Dungeon and zone details follow the corresponding Codex guides.
-- An Earnest Proposition contacts are from the Forever quest records (8905, 8915).
local ONYXIA = {
  Alliance = { guide = "onyxia-attunement", finish = 6502, steps = {
    { "Start Dragonkin Menace", "Speak to Helendis Riverhorn at Morgan's Vigil (85.8, 69.0) in the Burning Steppes. The quest opens at 48. Hunt the dragonkin north of the camp and return to Helendis.", 4182 },
    { "Follow The True Masters", "Take the report to Magistrate Solomon in Lakeshire, then speak to Highlord Bolvar in Stormwind Keep. Return through Lakeshire to Marshal Maxwell at Morgan's Vigil.", 4224 },
    { "Find Marshal Windsor", "Find Windsor in the Blackrock Depths Detention Block, then report back to Maxwell with Abandoned Hope.", 4242 },
    { "Find the note and Windsor's information", "Loot A Crumpled Up Note from enemies in Blackrock Depths after Abandoned Hope. Return to Windsor and recover his information from General Angerforge and Golem Lord Argelmach.", 4282 },
    { "Break Windsor out", "Escort Windsor out during Jail Break! and return to Maxwell.", 4322 },
    { "Meet Windsor in Stormwind", "Take Stormwind Rendezvous from Maxwell, then speak to Squire Rowe just inside the Stormwind gates to summon Windsor. Follow him to Stormwind Keep and finish The Great Masquerade with Bolvar.", 6403 },
    { "Get your Drakefire Amulet", "For The Dragon's Eye, use the blue rune inside Mazthoril to reach Haleh above the cave. Accept Drakefire Amulet, loot Drakkisath's blood in Upper Blackrock Spire and bring it back. Carry the amulet into the raid.", 6502 },
  } },
  Horde = { guide = "attunement-onyxia-horde", finish = 6602, steps = {
    { "Start at Kargath", "Talk through Warlord Goretooth's dialogue in Kargath (5.8, 47.5), Badlands. If he gives you his command as an item, use it from your bags. Check for Warlord's Command in your log before entering Lower Blackrock Spire.", 4903, "accept" },
    { "Complete Warlord's Command", "Defeat Highlord Omokk, War Master Voone and Overlord Wyrmthalak in Lower Blackrock Spire. Look for the loose Important Blackrock Documents near the Spire generals before leaving. Take them back to Goretooth.", 4903 },
    { "Bring Rend's head to Thrall", "Take Eitrigg's Wisdom to Grommash Hold in Orgrimmar. Speak to Eitrigg, then Thrall. Accept For The Horde! before your Upper Blackrock Spire run and bring Rend Blackhand's head back to Thrall.", 4974 },
    { "Find Rexxar and meet Myranda", "Follow Thrall's story to Rexxar on the Desolace-Feralas road, then take his testament to Myranda the Hag in the Western Plaguelands.", 6568 },
    { "Get the disguise", "Take Oculus Illusions from Myranda before Upper Blackrock Spire and loot 20 Black Dragonspawn Eyes. Return to Myranda for the disguise amulet, then use it before approaching Emberstrife in the Wyrmbog.", 6570 },
    { "Pass Emberstrife's tests", "Bring him the skulls of Scryer, Somnus, Chronalis and Axtroz. Take the Dull Drakefire Amulet back to Rexxar.", 6601 },
    { "Get your Drakefire Amulet", "Defeat General Drakkisath in Upper Blackrock Spire for his blood and return to Rexxar. Keep the amulet in your bags for the raid.", 6602 },
  } },
}

local SCHOLOMANCE = {
  Alliance = { guide = "scholomance-key", finish = 5505, steps = {
    { "Start at Chillwind Camp", "Take the Plaguelands call to arms to Commander Ashlam Valorfist in Western Plaguelands. Complete Clear the Way.", 5092 },
    { "Mark the towers and collect fragments", "Do All Along the Watchtowers, then take Scholomance and Skeletal Fragments from Alchemist Arbington.", 5537 },
  } },
  Horde = { guide = "scholomance-key-horde", finish = 5511, steps = {
    { "Start at the Bulwark", "Take the Plaguelands call to arms to High Executor Derrington. Complete Scarlet Diversions at the nearby Scarlet camp.", 5096 },
    { "Mark the towers and collect fragments", "Do All Along the Watchtowers, then take Scholomance and Skeletal Fragments from Apothecary Dithers.", 964 },
  } },
}

local COMMISSION = {
  Alliance = { "Pick up the commission", "Speak to Argent Officer Pureheart at Chillwind Camp (43.0, 83.6) in Western Plaguelands.", 5401 },
  Horde = { "Pick up the commission", "Speak to Argent Officer Garush at the Bulwark (83.2, 68.5) on the Tirisfal side of the Western Plaguelands border.", 5405 },
}

local function tasksFor(faction)
  local onyxia, scholo, commission = ONYXIA[faction], SCHOLOMANCE[faction], COMMISSION[faction]
  local horde = faction == "Horde"
  return {
    { id = "onyxia", title = "Onyxia's Lair", level = 55, priority = "Required for Onyxia",
      summary = "The raid is open: 40 players, one lockout a week. Everyone needs their own Drakefire Amulet, so start the chain early.",
      raid = "raid-onyxias-lair", guide = onyxia.guide, finish = onyxia.finish, steps = onyxia.steps },
    { id = "barrow", title = "Barrow Deeps", level = 60, priority = "10 players, no attunement",
      summary = "The first raid to run at 60. Eight bosses and a hidden ninth, with a prison door that needs a brooch.",
      guide = "raid-barrow-deeps", steps = {
        { "Form a group of ten", "Two tanks, two healers and six damage dealers handle every boss; bring a third healer for the hidden one. Pack frost, shadow and fire protection potions, poison cures and someone who removes curses." },
        { "Clear the five open bosses", "Go in from Winterspring (49.8, 47.2), Mount Hyjal (70.0, 62.0) or the portal at the end of Blackmaw Hold. Chillhowl, Elder Tangleclaw, Khalith, the Well of Sorrow and Amethrax can be done in any order. Loot a corrupted shard from each." },
        { "Take the gemstone to The Watchers", "Join the five shards into a Corrupted Gemstone and take its quest to Thera Duskwhisper (52.9, 40.4) in Winterspring." },
        { "Earn the Brooch of the Wardens", "The raid's smaller enemies give reputation with The Watchers only up to Friendly. After that it comes from the first five bosses each week and the Unsullied Owl Statuette, a rare drop. Once they honor you, buy the Intricate Filigree from Nelanna Keeneye (52.8, 40.4) for 200 gold. The brooch also takes 2 Arcanite Bars and a Greater Eternal Essence." },
        { "Open Vord'anaar Prison", "One brooch opens the door for the whole raid. Behind it wait Ravus and Darlissa, Del'lynar Songwood and Sonya Darkhallow. Resurrect Sonya and talk to her to find Umbrinoth." },
      } },
    { id = "summit", title = "Hyjal Summit", level = 60, priority = "20 players, no attunement",
      summary = "Thirteen bosses in three wings and the Rootspire. The gear from the Barrow Deeps and the dungeons gets you ready.",
      guide = "raid-hyjal-summit", steps = {
        { "Learn the Summit flight path", "Quest through Mount Hyjal to the Summit of Eternity and learn the flight path at its camp. The raid entrance is to the east (89.8, 32.7)." },
        { "Form a group of twenty", "Two tanks and four or five healers for most fights, four tanks for the Council of Thorns. Bring dispels, curse and poison removal and an interrupt order." },
        { "Beat Bandalar and clear the wings", "Bandalar, Summit Guardian opens the way. Clear the Undergrove, the Southern Peaks and the Verdant Labyrinth in any order." },
        { "Climb the Rootspire", "It opens once all nine wing bosses are dead. Fight the Council of Thorns, Nythus the Dreambound and The Wild King. Take Jereman's quest after Nythus." },
      } },
    { id = "tier1", title = "Tier 1 armor", level = 60, priority = "Raid tokens and dungeon items",
      summary = "Each piece takes a raid token and an item from a level 60 dungeon. Collect the dungeon items before the raid drops your token.",
      guide = "raid-hyjal-summit", steps = {
        { "Know your token", "Harbinger tokens are for warriors, shamans and warlocks, Sentinel for paladins, rogues and priests, Warden for hunters, mages and druids. Hand every piece in to Loren Ravenlock (68.6, 47.6) in Mount Hyjal." },
        { "Helm: The Eyes of the Spire", "Token: Onyxia. Bring the Eye of Blackhand (Rend) and the Eye of Drakkisath (Drakkisath) from Upper Blackrock Spire." },
        { "Shoulders: The Weight of the World", "Token: Kathris the Haunted in Hyjal Summit. Bring the Mantle of the Grand Crusader (Balnazzar) and the Shattered Pauldron of Rivendare (Baron Rivendare), one from each side of Stratholme." },
        { "Chest: Heart of Flesh, Heart of Stone", "Token: The Wild King in Hyjal Summit. Bring the Direhorn Matriarch's Heart and the Stone Heart of the Watcher from Shaper's Terrace." },
        { "Gloves: Blood Pact", "Token: Ravus and Darlissa in the Barrow Deeps. Bring the Blood of Immol'thar from Dire Maul West." },
        { "Legs: A Kingly Tribute", "Token: Sonya's Cache of the Wardens in the Barrow Deeps. Bring the Crown Jewels of Eldre'Thalas from the tribute chest in Dire Maul North." },
        { "Boots: The Path of Frost", "Token: Tracker Stillwind in Hyjal Summit. Bring an Everfrost Sample (Ras Frostwhisper) and Gandling's Signet Ring (Darkmaster Gandling) from Scholomance." },
      } },
    { id = "dungeon-set", title = "Dungeon Set 1", level = 55, priority = "Gear to save",
      summary = "Save your class set pieces from late-level dungeons for Dungeon Set 2 (Tier 0.5) upgrades.",
      steps = {
        { "Keep your class set drops", "Use the checklist below to plan your dungeon runs. Start with the bracers for your first upgrade at 58. Collect the remaining pieces while you work through the chain." },
        { "Ask about An Earnest Proposition", horde
          and "At 58, look for Mokvar in the Valley of Wisdom (34.9, 38.3), Orgrimmar. Pick up An Earnest Proposition before farming. Bring your bracers, 20 gold and the 15 samples named in your quest log. The Horde quest record lists venom from spiders and scorpids in Silithus."
          or "At 58, look for Deliana in the High Seat (43.5, 52.6), Ironforge. Pick up An Earnest Proposition before farming. Bring your bracers, 20 gold and 15 Winterspring Blood Samples from frostsabers and bears." },
      } },
    { id = "shadowforge", title = "Shadowforge Key", level = 52, priority = "Blackrock Depths shortcut",
      summary = "Take Dark Iron Legacy before a Blackrock Depths run. The first quest opens at 48.",
      guide = horde and "shadowforge-key-horde" or "shadowforge-key", finish = 3802, steps = {
        { "Talk to Franclorn Forgewright", "As a ghost, speak to Franclorn on the ledge in the middle of Blackrock Mountain. Finish his first conversation and accept the second Dark Iron Legacy before returning to your body.", 3801 },
        { "Recover Ironfel", "Kill Fineous Darkvire near the Black Anvil in Blackrock Depths and loot Ironfel. Take it to Franclorn's statue in the Shrine of Thaurissan to receive the key.", 3802 },
      } },
    { id = "scholomance", title = "Skeleton Key", level = 55, priority = "Scholomance group key",
      summary = "Start the Plaguelands quests before you put together a Scholomance run.",
      guide = scholo.guide, finish = scholo.finish, steps = {
        scholo.steps[1], scholo.steps[2],
        { "Forge the key", "Hand in the fragments to your alchemist and take Mold Rhymes With... to Krinkle Goodsteel in Gadgetzan with 15 gold. Accept Fire Plume Forged, then use the mold with two Thorium Bars beside the lava at Fire Plume Ridge in Un'Goro. Return to your alchemist.", horde and 5802 or 5801 },
        { "Finish the Skeleton Key", "Pick up Araj's Scarab from your alchemist before you go. Bring a group to kill Araj in the center of Andorhal and loot his scarab. Return to the alchemist, then accept and turn in The Key to Scholomance.", scholo.finish },
      } },
    { id = "seal", title = "Seal of Ascension", level = 57, priority = "Upper Blackrock Spire group key",
      summary = "Pick up this chain in Lower Blackrock Spire so you can collect its gems during your run.",
      guide = horde and "ubrs-seal-horde" or "ubrs-seal", finish = 4743, steps = {
        { "Find Vaelan", "Loot an Unadorned Seal of Ascension from the Spire's orcs. Speak to the Scarshield Infiltrator on the ledge near the start of Lower Blackrock Spire and follow his dialogue.", 4742, "accept" },
        { "Collect the three gemstones", "Defeat Highlord Omokk, War Master Voone and Overlord Wyrmthalak in Lower Blackrock Spire, then return to Vaelan with their gems and the seal.", 4742 },
        { "Forge the seal", "Open Vaelan's Gift for the Orb of Draconic Energy. Bring a group to Emberstrife in the Wyrmbog (56.7, 87.7). When his will falters, stop damage and place the Unforged Seal in front of him. Use the orb, aim his flame at the seal, then pick it up and return to Vaelan.", 4743 },
      } },
    { id = "city-key", title = "Key to the City", level = 58, priority = "Stratholme service gate",
      item = 12382, guide = "dungeon-stratholme", summary = "Enter through the main gate on your first run and pick up the key for the service entrance.",
      steps = {
        { "Loot Magistrate Barthilas", "Use the main entrance by the west gate in Eastern Plaguelands. Look for Magistrate Barthilas near the service gate inside Stratholme. Kill him and loot the Key to the City." },
      } },
    { id = "crescent", title = "Crescent Key", level = 58, priority = "Dire Maul North and West",
      item = 18249, guide = "dungeon-dire-maul-east",
      summary = "Get the key on a Dire Maul East run to open the North and West wings.",
      steps = {
        { "Chase Pusillin through Dire Maul East", "At the East entrance, speak to Pusillin. Follow him and talk again each time he stops. At his final stop, finish the dialogue, defeat him and loot the Crescent Key." },
      } },
    { id = "commission", title = "Argent Dawn Commission", level = 50, priority = "Dungeon reputation",
      guide = "argent-dawn-commission",
      summary = "Get your commission before fighting undead in the Plaguelands, Scholomance or Stratholme.",
      steps = {
        commission,
        { "Equip it for your runs", "Wear the trinket so eligible undead can drop Scourgestones. Save them for Argent Dawn turn-ins." },
      } },
    { id = "hyjal", title = "Mount Hyjal", level = 57, priority = "Late leveling",
      summary = "Open a late-level questing option through Winterspring and start the local quest chains.",
      guide = "prep-mount-hyjal", steps = {
        { "Start in Everlook", "Learn your faction's flight path. Ask Evie for the shrouding potion quest, gather five chimaera furs and five owl feathers west of town, then bring them back to Evie.", 92859 },
        { "Cross Darkwhisper Gorge", "Ride south from Everlook to the mouth of Darkwhisper Gorge (60.3, 73.0). Use the shrouding potion before the elite demons. Follow the gorge floor to the tunnel at the far west end (51.0, 83.5)." },
        { "Quest in the foothills", "Follow the road west out of the tunnel. Start with " .. (horde and "Thark Gorax" or "Quintus Wainworth") .. " near 79.9, 70.7 and learn the Tainted Foothills flight path." },
      } },
    { id = "core", title = "Molten Core shortcut", level = 55, priority = "Raid not open yet",
      summary = "Molten Core isn't open yet. Attune with Lothos Riftwaker now, and he can send you straight in once it is.",
      guide = horde and "molten-core-attunement-horde" or "molten-core-attunement", finish = 7848, steps = {
        { "Take Attunement to the Core", "Lothos Riftwaker gives it on the ledge near the Blackrock Depths entrance.", 7848, "accept" },
        { "Pick up the Core Fragment", "Take the fragment near the Molten Core portal inside Blackrock Depths, then return to Lothos.", 7848 },
      } },
  }
end

local TASKS = { Alliance = tasksFor("Alliance"), Horde = tasksFor("Horde") }

-- These turn-ins already have a quest event in Journey. Give that event a
-- specific endgame entry instead of writing a second entry for the same quest.
local JOURNEY_QUESTS = {
  [6502] = { "onyxia", "Earned the Drakefire Amulet and unlocked Onyxia's Lair.", "Attunement" },
  [6602] = { "onyxia", "Earned the Drakefire Amulet and unlocked Onyxia's Lair.", "Attunement" },
  [3802] = { "shadowforge", "Recovered the Shadowforge Key from Franclorn's shrine.", "Blackrock Depths" },
  [5505] = { "scholomance", "Earned the Skeleton Key to Scholomance.", "Dungeon access" },
  [5511] = { "scholomance", "Earned the Skeleton Key to Scholomance.", "Dungeon access" },
  [4743] = { "seal", "Forged the Seal of Ascension and opened the way to Upper Blackrock Spire.", "Dungeon access" },
  [7848] = { "core", "Returned the Core Fragment and earned the Molten Core shortcut.", "Attunement" },
  [5401] = { "commission", "Received the Argent Dawn Commission for your work in the Plaguelands.", "Reputation" },
  [5405] = { "commission", "Received the Argent Dawn Commission for your work in the Plaguelands.", "Reputation" },
}

function ns.prepJourneyQuest(id) return JOURNEY_QUESTS[id] end

local function gameDone(step)
  local id = step[3]
  if not id then return false end
  local entry = Q.log(id)
  return Q.turnedIn(id) or entry and (step[4] == "accept" or step[4] == "complete" and entry.ready) or false
end

local ICONS = {
  onyxia = "INV_Misc_Head_Dragon_Black", shadowforge = "INV_Misc_Key_08",
  scholomance = "INV_Misc_Key_03", seal = "INV_Jewelry_Ring_32",
  ["city-key"] = "INV_Misc_Key_09", crescent = "INV_Misc_Key_10",
  commission = "INV_Jewelry_Talisman_08", hyjal = "INV_Misc_Map_01",
  barrow = "INV_Misc_Key_13", summit = "Spell_Nature_ResistNature", tier1 = "INV_Helmet_06",
  ["dungeon-set"] = "INV_Chest_Chain_07", core = "Spell_Fire_LavaSpawn",
}
local ACCESS = { shadowforge = true, scholomance = true, seal = true, ["city-key"] = true, crescent = true }
local RAIDS = { barrow = true, summit = true, tier1 = true, core = true }
local BOOK = "INV_Misc_Book_09"

local function taskProgress(task, saved, gear)
  local done, first = 0, nil
  local cleared, confirmed = {}, {}
  local manual = saved and saved[task.id]
  local finished = task.finish and Q.turnedIn(task.finish) or task.item and Q.itemCount(task.item) > 0
  for i, step in ipairs(task.steps) do
    if gear and i == 1 then
      confirmed[i] = gear.count == #gear.set
      cleared[i] = confirmed[i]
    else
      confirmed[i] = finished or gameDone(step)
      cleared[i] = confirmed[i] or manual and manual[i]
    end
    if cleared[i] then done = done + 1
    elseif not first then first = i end
  end
  local section = task.guide and Q.section(task.guide)
  local following = section and Q.guideEnabled() and Q.followingPrep(section)
  return { task = task, done = done, first = first, cleared = cleared, confirmed = confirmed,
    manual = manual, gear = gear, section = section, following = following }
end

local function meter(U, x, y, w, done, total, color, h, track)
  h = h or 4
  if ns.art.kit() and not track then ns.art.book.kit.bar(U, x, y, w, math.min(done, total - 0.01), total, color, h); return end
  U.rect(x, y, w, h, track or C.code, "border", 1)
  if done > 0 then U.rect(x, y, w * done / total, h, color, "border", 2) end
end

local active, selectedStep, backTo, lastTask

local function openTask(U, id, from)
  active, selectedStep, backTo = id, nil, from
  if id and id ~= "dungeon-plan" then lastTask = id end
  U.refreshTop()
end

local function actionLabel(progress)
  if not progress.first then return "Review guide" end
  return progress.done == 0 and "Start guide" or "Continue guide"
end

local function progressLabel(entry)
  if entry.gear then return entry.gear.count .. "/" .. #entry.gear.set .. " collected" end
  return entry.done .. "/" .. #entry.task.steps .. " complete"
end

local Book = ns.art.book

local function seal(U, icon, x, y, size, edge)
  U.rect(x, y, size, size, edge, "border", 2)
  U.rect(x + 1, y + 1, size - 2, size - 2, C.code, "border", 3)
  U.icon(icon, x + 3, y + 3, size - 6):EnableMouse(false)
end

local function coverFrame(U, w, h)
  local gold = C.gold
  local tool = { gold[1], gold[2], gold[3], 0.45 }
  if ns.art.kit() then U.slice(6, 6, w - 12, h - 12, "card", nil, nil, -6); return tool end
  Book.frame(U, 6, 6, w - 12, h - 12, tool, -6)
  Book.frame(U, 9, 9, w - 18, h - 18, { gold[1], gold[2], gold[3], 0.18 }, -6)
  return tool
end

local function paperButton(U, P, x, y, w, label, onClick, selected, icon)
  local tone = selected and P.gold or P.ink
  local inset = icon and 36 or 9
  local height = U.T(label, x + inset, y + 6, w - inset - 9, "body", tone)
  local h = math.max(25, height + 12)
  if icon then U.icon(icon, x + 7, y + math.floor((h - 20) / 2), 20):EnableMouse(false) end
  U.rect(x, y, w, h, P.wash, nil, -2)
  Book.frame(U, x, y, w, h, selected and P.gold or P.edge)
  U.hit(x, y, w, h, label, nil, onClick, label)
  return y + h + 5
end

local function bookLayout(U, P, w, y, split, viewport)
  local edge, spine, pad = 12, 16, 16
  if viewport then edge, spine, pad = 16, 22, 22 end
  local pages = w - 2 * edge - spine
  local leftPage = math.floor(pages * split)
  local rightX = edge + leftPage + spine
  return { U = U, P = P, w = w, y = y, edge = edge, spine = spine, viewport = viewport,
    leftPage = leftPage, rightPage = pages - leftPage,
    lx = edge + pad, lw = leftPage - 2 * pad,
    rx = rightX + pad, rw = pages - leftPage - 2 * pad }
end

local function bookFinish(V, ly, ry, minimum)
  local U, P, edge, leftPage = V.U, V.P, V.edge, V.leftPage
  local viewportMinimum = (V.viewport or 0) - V.y - edge - 4
  local h = math.max(minimum or 0, math.max(ly, ry) - V.y + 16, viewportMinimum)
  Book.sheet(U, P, edge, V.y, leftPage, h, "left")
  Book.sheet(U, P, edge + leftPage + V.spine, V.y, V.rightPage, h, "right")
  Book.gutter(U, edge + leftPage, V.y, V.spine, h)
  local bottom = V.y + h + edge
  Book.leather(U, C, 0, 0, V.w, bottom)
  return bottom + 4
end

local function bookHeader(U, w, back, onBack, icon, title, meta, summary)
  local backW = math.min(186, w - 44)
  U.T("<  " .. back, 22, 16, backW, "label", C.gold)
  U.hit(16, 11, backW + 10, 24, back, nil, onBack, back)
  local titleX, textW = 81, w - 103
  local y = 40
  y = y + U.T(title, titleX, y, textW, "title", C.titleInk or C.light) + 4
  y = y + U.T(meta, titleX, y, textW, "small", C.gold) + 6
  y = y + U.T(summary, titleX, y, textW, "body", C.light) + 4
  local h = math.max(101, y + 13)
  seal(U, icon, 21, 40, 46, C.gold)
  coverFrame(U, w, h)
  return h + 8
end

local function coverLink(U, x, y, w, label, onClick, main)
  if main and ns.art.kit() then
    U.btn(label, x, y, w, onClick).codexLabel = label
    return y + 30
  end
  local h = U.T(label, x + 7, y + 4, w - 28, "label", C.gold) + 8
  U.chev(x + w - 19, y + 3, 12, C.gold)
  if ns.art.kit() then U.slice(x, y, w, h, "slot", nil, nil, -5) else Book.frame(U, x, y, w, h, C.edgeSoft) end
  U.hit(x, y, w, h, label, nil, onClick, label)
  return y + h + 5
end

local function cover(U, w, level, entry, recent, roomy)
  local task = entry.task
  local split = math.floor(w * 0.35)
  local textX, textW = split + 86, w - split - 106
  local introW = split - 38
  local titleH = U.T("Max Level Prep", 20, 16, introW, "title", C.titleInk or C.light)
  local introY = 16 + titleH + 3
  local introH = U.T("Level " .. level, 21, introY, introW, "small", C.dim)
  local links = coverLink(U, 20, introY + introH + 8, introW, "Plan my next dungeon",
    function() openTask(U, "dungeon-plan") end, true)
  if recent then
    links = coverLink(U, 20, links, introW, "Resume " .. recent.title,
      function() openTask(U, recent.id) end)
  end
  local y = 15 + U.T("RAID ATTUNEMENT", textX, 15, textW, "label", C.gold) + 3
  y = y + U.T(task.title, textX, y, textW, "head", C.titleInk or C.light) + 4
  local current = entry.first and task.steps[entry.first][1] or "Attunement complete"
  if roomy then
    y = y + U.T(task.summary, textX, y, textW, "reading", C.light) + 6
  end
  y = y + U.T(current, textX, y, textW, roomy and "body" or "small", C.light) + 8
  local caption = progressLabel(entry) .. (entry.following and "  |  Live guide" or "")
  y = y + U.T(caption, textX, y, textW, "small", C.dim) + 5
  meter(U, textX, y, textW, entry.done, #task.steps, C.gold, 3)
  y = y + 10
  local own, pressed = ns.art.kit(), actionLabel(entry) .. ": " .. task.title
  if own then
    local bw = math.min(170, textW)
    U.btn(actionLabel(entry), textX + textW - bw, y + 2, bw, function() openTask(U, task.id) end, true).codexLabel = pressed
    y = y + 24
  else
    y = y + U.T(actionLabel(entry) .. "  >", textX, y, textW, "label", C.gold, "RIGHT")
  end
  local h = math.max(112, links + 10, y + 14)
  local tool = coverFrame(U, w, h)
  U.rect(split, 16, 1, h - 32, tool, "border")
  seal(U, ICONS.onyxia, split + 15, math.floor((h - 56) / 2), 56, C.gold)
  U.hit(split + 8, 8, w - split - 16, own and y - 32 or h - 16, task.title, task.summary, function() openTask(U, task.id) end, pressed)
  return h + 8
end

local function linkRow(U, P, x, y, w, icon, title, caption, tip, onClick, label, tone, highlighted)
  local textW = w - 59
  seal(U, icon, x + 3, y + 6, 27, highlighted and tone or P.edge)
  local bottom = y + 5 + U.T(title, x + 37, y + 5, textW, "body", P.ink)
  if caption then
    bottom = bottom + 2
    bottom = bottom + U.T(caption, x + 37, bottom, textW, "small", tone or P.inkSoft)
  end
  local h = math.max(38, bottom - y + 6)
  if highlighted then U.rect(x, y + 2, w, h - 3, P.wash, nil, -2) end
  U.chev(x + w - 16, y + math.floor((h - 12) / 2), 12, P.gold)
  U.rect(x + 2, y + h, w - 4, 1, P.edgeSoft, "border")
  U.hit(x, y, w, h, title, tip, onClick, label)
  return y + h + 1
end

local function entryLine(U, P, x, y, w, entry, level, rowHeight)
  local task = entry.task
  local tone = entry.following and P.accent or not entry.first and P.green or P.inkSoft
  local progress = progressLabel(entry)
  if entry.first or entry.following then
    local caption = entry.following and "Live guide"
      or (level < task.level and ("Suggested " .. task.level .. "+") or task.priority)
    progress = caption .. "  |  " .. progress
  end
  local icon = ICONS[task.id] or BOOK
  local click = function() openTask(U, task.id) end
  local label = actionLabel(entry) .. ": " .. task.title
  if rowHeight then
    local selected = entry.following or not entry.first
    local top, textX, textW = y, x + 57, w - 90
    seal(U, icon, x + 10, top + 12, 36, selected and tone or P.edge)
    y = y + 9 + U.T(task.title, textX, y + 9, textW, "head", P.ink) + 3
    y = y + U.T(task.summary, textX, y, textW, "reading", P.ink) + 6
    local metaY = math.max(y, top + rowHeight - 24)
    y = metaY + U.T(progress, textX, metaY, textW, "small", tone) + 8
    local total = entry.gear and #entry.gear.set or #task.steps
    local done = entry.gear and entry.gear.count or entry.done
    meter(U, textX, y, textW, done, total, selected and tone or P.gold, 2, P.edgeSoft)
    y = y + 8
    U.rect(x, top, w, y - top, P.wash, nil, -2)
    Book.frame(U, x, top, w, y - top, selected and tone or P.edgeSoft)
    U.chev(x + w - 25, top + math.floor((y - top - 14) / 2), 16, P.gold)
    U.hit(x, top, w, y - top, task.title, task.summary, click, label)
    return y + 9
  end
  return linkRow(U, P, x, y, w, icon, task.title, progress, task.summary, click, label, tone,
    entry.following or not entry.first)
end

local function chapterHeading(U, P, title, x, y, w)
  local h = U.T(title, x, y, w, "label", P.ink, "CENTER")
  return y + h + Book.ornament(U, P, x + 10, y + h + 1, w - 20) + 5
end

local function spread(U, P, w, level, featured, raids, access, other, community, recent, viewport)
  local top = cover(U, w, level, featured, recent, viewport)
  local V = bookLayout(U, P, w, top, 0.5, viewport)
  local leftX, rightX, col = V.lx, V.rx, V.lw
  local left = chapterHeading(U, P, "RAIDS", leftX, top + 17, col)
  local right = chapterHeading(U, P, "DUNGEON KEYS & SHORTCUTS", rightX, top + 17, V.rw)
  local rowHeight
  if viewport then
    rowHeight = math.max(66, math.min(96, math.floor((viewport - math.max(left, right) - 30) / (#raids + #other)) - 10))
  end
  for _, entry in ipairs(raids) do left = entryLine(U, P, leftX, left, col, entry, level, rowHeight) end
  left = chapterHeading(U, P, "GEAR & OTHER PREP", leftX, left + 10, col)
  for _, entry in ipairs(other) do left = entryLine(U, P, leftX, left, col, entry, level, rowHeight) end
  for _, entry in ipairs(access) do right = entryLine(U, P, rightX, right, V.rw, entry, level, rowHeight) end
  local j = ns.journey
  if j and j.openEndgame then
    local event = j.latestEndgame()
    right = linkRow(U, P, rightX, right + 8, V.rw, "INV_Misc_Book_11", "Endgame in Journey",
      event and event.s or "Attunements, keys and endgame milestones", event and event.s, j.openEndgame, "Endgame in Journey")
  end
  if #community > 0 then
    left = chapterHeading(U, P, "COMMUNITY GUIDES", leftX, math.max(left, right) + 14, col)
    for _, entry in ipairs(community) do left = entryLine(U, P, leftX, left, col, entry, level, rowHeight) end
  end

  return bookFinish(V, left, right)
end

ns.prepBook = { layout = bookLayout, finish = bookFinish, header = bookHeader, heading = chapterHeading,
  button = paperButton }

local function routeActions(U, P, x, y, w, entry, openGuide)
  local section, following = entry.section, entry.following
  if not section then return y end
  local enabled = Q.guidanceMode() ~= "off"
  local minimum = enabled and Q.guideMinimum(section)
  local actions = {}
  if enabled and not minimum then
    actions[#actions + 1] = { following and "Show step window" or "Load step guide", function()
      selectedStep = nil
      ns.followPrepQuestGuide(section)
      U.refreshTop()
    end, true }
  end
  if openGuide then
    local raid = entry.task.raid and Q.section(entry.task.raid)
    if raid then actions[#actions + 1] = { "Open raid guide", function() openGuide(raid) end } end
    actions[#actions + 1] = { section.raid and "Open raid guide" or "View full route", function() openGuide(section) end }
  end
  if following and section.side then
    local label = Q.guidanceMode() == "prep" and "Stop step guide" or "Return to leveling"
    actions[#actions + 1] = { label, function() ns.returnFromPrepQuestGuide(section) end }
  end
  if minimum or #actions > 0 then
    U.rect(x, y, w, 1, P.edgeSoft, "border")
    y = y + 11
  end
  if minimum then
    y = y + U.T("Live guide opens at level " .. minimum .. ".", x, y, w, "small", P.inkSoft) + 9
  end
  if #actions == 0 then return y end
  local each = math.min(172, math.floor((w - (#actions - 1) * 8) / #actions))
  local bottom = y
  for i, action in ipairs(actions) do
    if each >= 140 then
      bottom = math.max(bottom, paperButton(U, P, x + (i - 1) * (each + 8), y, each, action[1], action[2], action[3]))
    else
      bottom = paperButton(U, P, x, bottom, math.min(w, 172), action[1], action[2], action[3])
    end
  end
  return bottom
end

local function liveCard(U, P, x, y, w, row)
  local step = row.step
  local style = ns.questKindStyle(ns.questStepKind(step), step)
  local art = ns.questIcon(step)
  local xText = x
  if art then
    U.icon(art, x, y, 21):EnableMouse(false)
    xText = x + 29
  end
  local h = U.T("LIVE STEP  |  " .. style.label, xText, y + 4, w - (xText - x), "label", P.accent)
  y = y + math.max(21, h + 4) + 7
  y = y + U.T(Q.label(step), x, y, w, "head", P.ink) + 9
  return y + U.T(Q.detail(step, row.requiredFor), x, y, w, "body", P.ink) + 16
end

local function milestoneStatus(entry, i)
  if entry.cleared[i] then return "Done" end
  local quest = entry.task.steps[i][3]
  local log = quest and Q.log(quest)
  if log then return log.ready and "Ready" or "In log" end
  if entry.first == i then return "Next" end
  return "To do"
end

local function milestoneIndex(U, P, x, y, w, entry, current, live)
  y = chapterHeading(U, P, live and "PREP MILESTONES" or "GUIDE STEPS", x, y, w)
  for n, row in ipairs(entry.task.steps) do
    local top = y
    local selected = current == n
    local status = milestoneStatus(entry, n)
    local tone = entry.cleared[n] and P.green or selected and P.accent or P.inkSoft
    if entry.gear and n == 1 then status = entry.gear.count .. "/" .. #entry.gear.set .. " collected" end
    Book.frame(U, x + 7, y + 7, 21, 19, selected and P.gold or P.edgeSoft, 1)
    U.T(entry.cleared[n] and "+" or tostring(n), x + 7, y + 10, 21, "small", tone, "CENTER")
    local textX, textW = x + 36, w - 44
    y = y + 6 + U.T(row[1], textX, y + 6, textW, "body", P.ink) + 2
    y = y + U.T(status, textX, y, textW, "small", tone) + 7
    U.rect(x, y, w, 1, P.edgeSoft, "border")
    if selected then
      U.rect(x, top, w, y - top, P.wash, nil, -2)
      U.rect(x, top + 3, 2, y - top - 6, P.gold, "border", 2)
    end
    U.hit(x, top, w, y - top, row[1], row[2], function() selectedStep = n; U.refreshTop() end,
      "Preview: " .. row[1])
    y = y + 2
  end
  return y
end

local function stepReader(U, P, x, y, w, entry, db, live, i)
  local task = entry.task
  local step = task.steps[i]
  local showingGear = entry.gear and i == 1
  if live and not selectedStep then return liveCard(U, P, x, y, w, live) end
  local status = (live and "STEP PREVIEW") or (entry.cleared[i] and "COMPLETE")
    or (entry.first == i and "CURRENT STEP" or "STEP PREVIEW")
  y = y + U.T(status .. "  |  Step " .. i .. " of " .. #task.steps, x, y, w, "label", P.accent) + 8
  y = y + U.T(step[1], x, y, w, "head", P.ink) + 9
  y = y + U.T(step[2], x, y, w, w >= 400 and "reading" or "body", P.ink) + 13
  if live then
    y = paperButton(U, P, x, y, math.min(w, 172), "Back to live step", function()
      selectedStep = nil
      U.refreshTop()
    end)
  elseif entry.confirmed[i] and not showingGear then
    y = y + U.T("Completed in game", x, y, w, "small", P.green) + 8
  elseif not showingGear then
    U.check("Done", x, y, entry.manual and entry.manual[i], function()
      db.maxLevelPrep = db.maxLevelPrep or {}
      local manual = db.maxLevelPrep[task.id] or {}
      db.maxLevelPrep[task.id] = manual
      manual[i] = not manual[i] or nil
      selectedStep = nil
      U.refresh()
    end, step[1], P.ink)
    y = y + 32
  end
  local turnW = math.floor((w - 8) / 2)
  local bottom = y
  if i > 1 then
    bottom = paperButton(U, P, x, y, turnW, "Previous step", function()
      selectedStep = i - 1
      U.refreshTop()
    end)
  end
  if i < #task.steps then
    bottom = math.max(bottom, paperButton(U, P, x + turnW + 8, y, turnW, "Next step", function()
      selectedStep = i + 1
      U.refreshTop()
    end))
  end
  y = bottom
  if not live and selectedStep and entry.first and entry.first ~= i then
    y = paperButton(U, P, x, y, math.min(w, 172), "Back to current step", function()
      selectedStep = nil
      U.refreshTop()
    end)
  end
  return y
end

local function taskSpread(U, P, w, entry, db, openGuide, viewport)
  local task = entry.task
  local meta = task.priority .. "  |  Suggested level " .. task.level .. "+  |  " .. entry.done .. "/" .. #task.steps .. " complete"
  local y = bookHeader(U, w, backTo and "Back to dungeon plan" or "Back to prep checklist",
    function() openTask(U, backTo) end, ICONS[task.id] or BOOK, task.title, meta, task.summary)
  local V = bookLayout(U, P, w, y, 0.35, viewport)
  local live = entry.following and Q.routeRow()
  live = live and live.section == entry.section and live or nil
  local i = selectedStep or entry.first or #task.steps
  local left = milestoneIndex(U, P, V.lx, y + 17, V.lw, entry, (selectedStep or not live) and i, live)
  local right = stepReader(U, P, V.rx, y + 20, V.rw, entry, db, live, i)
  right = routeActions(U, P, V.rx, right + 3, V.rw, entry, openGuide)
  if entry.gear then right = ns.drawPrepGear(U, P, V.rx, right + 9, V.rw, entry.gear) end
  return bookFinish(V, left, right, 210)
end

function ns.renderMaxLevelPrep(U, W, level, openGuide, viewport)
  local faction = Q.try(UnitFactionGroup, "player")
  local defaults = TASKS[faction]
  if not defaults then
    local y = U.sectionTitle("Max Level Prep", 0)
    return y + U.T("Your faction's checklist will load when your character enters the world.", 0, y, W, "body", C.dim)
  end
  local P = Book.palette(C)
  if not C.eui then P.parch = { 0.77, 0.67, 0.52, 1 } end
  if active == "dungeon-plan" then
    return ns.drawPrepDungeon(U, P, W, level, faction, openGuide, function(id)
      openTask(U, id, id and "dungeon-plan")
    end, viewport)
  end
  local tasks = {}
  for _, task in ipairs(defaults) do tasks[#tasks + 1] = task end
  for _, guide in ipairs(ns.guidePacks.sections(faction)) do
    if guide.prep then tasks[#tasks + 1] = guide.prep end
  end
  local db, shown, featured, recent = ns.charDB()
  local raids, access, other, community = {}, {}, {}, {}
  for _, task in ipairs(tasks) do
    if task.id == lastTask then recent = task end
    local gear = task.id == "dungeon-set" and ns.prepGear() or nil
    local entry = taskProgress(task, db.maxLevelPrep, gear)
    if task.id == active then shown = entry end
    if task.id == "onyxia" then featured = entry
    else
      local group = task.id:match("^pack:") and community or RAIDS[task.id] and raids or ACCESS[task.id] and access or other
      group[#group + 1] = entry
    end
  end

  if shown then return taskSpread(U, P, W, shown, db, openGuide, viewport) end

  return spread(U, P, W, level, featured, raids, access, other, community, recent, viewport)
end

local gearEvents = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "PLAYERBANKSLOTS_CHANGED", "BANKFRAME_OPENED" }) do
  pcall(gearEvents.RegisterEvent, gearEvents, event)
end
if ns.perfWatch then ns.perfWatch(gearEvents, "MaxLevelPrep.lua") end
gearEvents:SetScript("OnEvent", function()
  local j = ns.journey
  if ns.started and j and j.recordPrep then
    if Q.itemCount(12382) > 0 then j.recordPrep("city-key", "Added the Key to the City to your collection.", "Stratholme") end
    if Q.itemCount(18249) > 0 then j.recordPrep("crescent", "Added the Crescent Key to your collection.", "Dire Maul") end
    local gear = ns.prepGear()
    if gear then
      if gear.count == #gear.set then
        j.recordPrep("dungeon-set", "Collected all eight class dungeon pieces for " .. gear.set.name .. ".", "Dungeon Set 1 and its upgrades")
      end
      if gear.upgrades == #gear.set then
        j.recordPrep("dungeon-set-upgraded", "Completed your class's Dungeon Set 2 upgrades.", gear.set.name)
      elseif gear.upgrades > 0 then
        j.recordPrep("dungeon-set-first-upgrade", "Added your first Dungeon Set 2 upgrade to your collection.", gear.set.name)
      end
    end
  end
  ns.refreshTab("prep")
  if ns.refreshQuestTab then ns.refreshQuestTab() end
end)

ns.addTab("prep", "Max Level Prep", function()
  local UI = ns.ui
  local width, height = UI.canvasSize()
  return ns.renderMaxLevelPrep(UI, width, UnitLevel("player") or 1,
    ns.openQuestGuide and function(guide) ns.openQuestGuide(guide, "prepTab") end, height)
end)
