<p align="center"><img src="media/logo.png" width="160" alt="Leveling Codex logo"></p>

# Leveling Codex

In-game companion for **The Leveling Codex** WoW: Forever leveling guides. It traces the talent to take each level (on the Codex guide's path, a recommended path for any spec, or a custom path you build), reminds you what to train, and sets up smart macros in one click. The Professions tab has 1–300 guides for Mining, Blacksmithing, Tailoring, Enchanting, Herbalism, Skinning, Leatherworking, Alchemy, Engineering, First Aid, Cooking, and Fishing, with a crafting window trace for guided recipes. Open it with `/codex` or the minimap book.

Optional integrations coordinate quest automation, place the step window beside your tracker, and point the arrow at nearby unfinished objectives. Compatible UI skins can also supply the window frame, panels, accent colour and font.

The Quests tab opens a journey board with connected area map previews and one selected quest panel. The previews use the client's map artwork and explored terrain; route cards show their zone, and dungeon cards label their entrance-area map. Browse six quest cards at a time within an area. The side rail opens route and dungeon tiles, quest-log categories, party panels and Options. Route previews leave your followed step alone; dungeon pickup plans stay separate from entering a run. Options groups route choices, display controls, helpers and party settings into focused pages.

WoW's **AddOns** list has one entry for each Codex feature. Keep **Leveling Codex: Core** enabled and select any combination of **Class & Leveling**, **Quest Guide**, **60 Prep**, **Loot**, **Professions**, **Journey**, **Stats**, **Auction House**, and **Utilities**. Restart WoW after upgrading so it discovers the new entries. The modules share your existing saved settings.

Using another questing guide? Uncheck **Leveling Codex: Quest Guide** to skip its routes and step window entirely. **60 Prep** has its own tab and saves checklist progress per character. To open live Prep routes alongside another guide, keep **Quest Guide** enabled and choose **Prep only** under **Settings > Questing > Quest guidance**. Choose **Off** for previews and checklists.

Addon authors can register their own routes and Prep checklists with the [public Guide Pack API](GUIDE_PACK_API.md). They can also add their own tab to the Codex window and write moments, pages and Trophies sections into the Journey with the [Add-on API](ADDON_API.md).

The **Loot** tab (`/codex loot`) finds equipment by slot, level and source, compares item links
and bag items with equipped gear, and tracks where to get upgrades. Profiles follow talent
paths or use your own weights and share codes. Tooltip advice, a separate gear-upgrade reward
marker, enchant suggestions and an optional target tracker use the same comparison rules.
Scores are advisory; unknown facts and unsupported effects remain labeled for review.

The **Journey** tab is a storybook of your adventure that writes itself as you play: chapters by level in a narrator's voice, your trail on the map, trophies, a page for each companion and the fellowships you form. At the auction house, eight Codex tabs (Codex, Market, Deals, Shopping, Crafting, Farms, Quick Sell, Scan) add a market view with charts and a ticker, a deal sniper, a crafting shopping list, craft-for-profit rankings, gold farms for your level, one-click selling with safety checks, realm-wide price sharing between Codex users and a per-character record of every trade; it works with Auctionator. The **Gold** page tracks your mount fund and gold by zone.

See [CURSEFORGE_DESCRIPTION.md](CURSEFORGE_DESCRIPTION.md) for the full feature list and [RELEASING.md](RELEASING.md) for how releases are published.

Fan-made. Not affiliated with or endorsed by Blizzard Entertainment.
