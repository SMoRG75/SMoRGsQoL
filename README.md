# SMoRG's QoL

**Hear your quest progress:** *"Work, work."* when you finish an objective, *"Work complete."* when the quest is done. Prefer the Alliance? Switch to the Human worker (*"More work?"* / *"Job's done!"*).

On top of the quest sounds come a bunch of small quality-of-life tweaks, each one **individually toggleable**. Works in Retail, WoW Forever, Classic Era, Anniversary and Mists of Pandaria Classic.

## What's new in 2.0.1

In **WoW Forever**, `/sqol thank` now recognizes refreshed buffs. Multiple buffs from the same player queue one thank-you, and the five-minute cooldown starts only after a successful chat call. See the [release notes](https://github.com/SMoRG75/SMoRGsQoL/releases/tag/v2.0.1).

## New in 2.0.0

**A new look. The same familiar convenience.**

Open `/sqol config` to browse settings by category. The window remembers your last category. Open **Adventure Recap** or **Characters Summary**, then choose **Back to settings** to return to the same spot.

On **Retail and WoW Forever**, the new **Dark UI** category gives you 15 independent choices. Try dark unit frames with square portraits, add rounded buff borders or change just the minimap header. All 15 are off by default. Blizzard's Edit Mode still controls placement.

**Restart the game after updating** to load the new files and artwork. Your saved settings carry over. See the [changelog](https://github.com/SMoRG75/SMoRGsQoL/releases/tag/v2.0.0) for all changes.

## Features

**Quests**
- 🔊 **Quest sounds** — Peon or Human worker voice lines when you finish an objective or a whole quest.
- 🤖 **Quest automation** — accepts regular, daily and weekly quests and turns in completed ones. Never picks a reward for you and never hands in gold, currency or non-quest items.
- 📡 **Smart Quest Radar** — a quest icon and objective counts (e.g. `2/8 · 1/5`) above the nameplates of units you still need.
- ⭐ **New WoW Forever quests** — a blue star on quests that are new in WoW Forever, in quest giver lists, the quest text, the quest log, the objective tracker and on the world map.
- 🏷️ **Nameplate objective counts** — quest progress above relevant nameplates.
- 🧭 **Auto-track new quests** in the objective tracker.
- 🎨 **Colored quest progress** — counts like `3/10` go from red through yellow to green, in chat and in the quest tracker.
- 📖 **Adventure Recap** — a window with this session's quests, reputation, playtime and top faction.

**Character, reputation & XP**
- 🧾 **Item level and speed** on your player frame.
- 🛡️ **Offer to equip upgrades** — when armor or a weapon that beats what you wear lands in your bags, a window asks whether to equip it. Uses Pawn's upgrade check when Pawn is installed, otherwise item level. Waits until combat ends. Retail and WoW Forever.
- 💤 **Characters Summary** — the **Characters Summary** button in the options window or `/sqol chars` lists every character on the account with its faction, its two primary professions, its gold (and the Alliance and Horde totals), its rested XP, whether it rests in an inn or city, and when it is full. Each character is saved when you log in; the others' rest is estimated since they logged out. Retail and WoW Forever.
- 🎨 **Colored XP/reputation numbers**, plus percentage left on both bars, rested XP on the XP bar and standing on the reputation bar.
- 🤝 **Auto-watch reputation** — switches to the faction you just gained reputation with.
- 🧠 **Reputation Memory** — returns to your preferred faction 10 seconds later.
- ✨ **Floating reputation gains** — `+25 Rep — Valarjar` near the screen center.
- 📈 **Floating skill gains** — `+1 Staves (18/20)` the same way when a profession or weapon skill goes up.
- 💬 **Floating combat banter** — **FIGHT**, **GG**, **PHEW CLOSE** or **NEXT TIME** near your character.
- ↕️ **Move the floating text** with the button in the options window or `/sqol movetext` — drag the bar, then click **Okay**. Retail and WoW Forever.

**Group**
- ⏱️ **Ready check countdown** and ⏳ **LFG queue pop countdown**.
- 👥 **Party member levels** on the party frames.
- 🙏 **Thank players who buff you** — in WoW Forever, use `/sqol thank` to thank other players for new or refreshed buffs in the open world, outside combat. A refresh counts when the same buff gains a later expiration time and the game identifies the caster. Buffs of any duration qualify.
  - Your next key press sends one emote ("thx for the buff, Name!"). Pending thanks expire after 60 seconds. Each player can have one pending thanks and a five-minute cooldown starts when the chat call succeeds.
  - Use `/sqol dbg` to see why a buff was skipped or a message was dropped. Run it again to turn debugging off.

**Dark UI**
- Find all fifteen independent options under **Dark UI** in `/sqol config` on Retail and WoW Forever. All are off by default. Changes made in combat wait until combat ends.
  - `/sqol darkminimap` — a dark, rounded background behind the zone name and clock on both round and square minimaps. Blizzard controls zone colors, tooltips, the calendar, tracking and Edit Mode placement.
  - `/sqol darkxp` (alias `/sqol darkrep`) — dark rounded XP and reputation bars without dividers. Keeps the original fill colors, rested XP and Edit Mode placement. **Color XP/reputation numbers** controls the text independently.
  - `/sqol darkunits` — square player and target portraits, level, name, health percentage and a thin resource bar. Blizzard's dragon frames the target portrait for elite, rare and rare elite enemies. Player, target, target-of-target, focus and focus-target health bars use class colors for players and nameplate colors for NPCs. NPCs without a readable nameplate use their selection color. These colors are dimmed to 70% of their original RGB values. Unavailable colors fall back to silver. Target-of-target and focus-target frames show a compact portrait, name and health bar.
    The group leader crown or guide icon sits above the player frame's left edge, opposite item level and movement speed.
    When Blizzard shows a second resource such as mana below Maelstrom or Astral Power, the player frame stacks both resource bars beneath health without changing the frame size.
    With **Buffs On Top** enabled for the target in Edit Mode, each row of buffs and debuffs starts at the dark target frame's left edge and grows to the right. This also applies when you target yourself. The separate player buff bar keeps its own layout.
  - `/sqol darkpet` — a compact frame for your own pet with a square portrait, level, name, health percentage and a thin resource bar. Uses the same muted NPC colors as Dark unit frames. When Blizzard shows the hunter pet's happiness icon, it gets a dark background and rounded border. Blizzard still controls the icon, tooltip, auras and Edit Mode placement. Restores Blizzard's frame when it displays the player in a vehicle.
  - `/sqol darkboss` — compact boss frames with square portraits on the right, muted NPC colors, health percentages and thin resource bars. Keeps Blizzard's cast bars, alternate power and Edit Mode layout. Empty slots use your character for the Edit Mode preview.
  - `/sqol darkparty` — dark backgrounds and rounded borders for both standard and raid-style party frames. Health bars use the same 70% class colors as Dark unit frames. Blizzard controls positioning, healing predictions, auras and role icons. Raid and pet frames are unchanged.
  - `/sqol darkraid` — dark raid frames with the same 70% class colors as party frames, in both combined and separate raid groups. Keeps the Edit Mode layout and Blizzard's healing and role indicators. Party frames, pets and tank targets are unaffected.
  - `/sqol darkarena` — dark arena opponent frames with the same 70% class colors as party and raid frames. Pre-match and stealth frames shade Blizzard's own colors. Keeps PvP indicators, cast bars, pet frames, right-click focus and Edit Mode placement intact.
  - `/sqol darkbars` — rounded action buttons, dark empty slots and outlined key bindings. Edit Mode still controls bar placement, rows, spacing and visibility.
  - `/sqol darkbuffs` — dark, rounded borders on your buff icons. The borders follow the icon size in Edit Mode. Blizzard still controls durations, stack counts, tooltips and the arrow that expands or collapses the row.
  - `/sqol darkcast` — dark cast bars for player, target, focus, all five bosses and arena opponents. Keeps the original spell fill, timer, interrupt shield and Edit Mode placement. Works independently of `/sqol darkboss` and `/sqol darkarena`.
  - `/sqol darkbags` — dark, rounded bag slots. Keeps the backpack counter and bag icons.
  - `/sqol darkmicro` — dark micro menu buttons with the original icons and notifications.
  - `/sqol darkquests` — a translucent objective tracker with warm headings and colored quest titles. Blizzard controls the quest list, grouping and buttons.
  - `/sqol darkmeter` — dark panels and silver rows on Blizzard's built-in damage meter. Enable the meter in the game settings to see it.
  - The skins use Blizzard's frames. Disable any other addon module replacing the same frames before testing.

**Interface**
- 🎯 **Target in unit tooltips** — who the unit is targeting, with a red `You` when it is you.
- 🎨 **Colorful unit tooltips**.
- 🔗 **Wowhead links** and the **Show web link** key binding.
- 🏹 **Range icon and distance** to your target on its nameplate.
- 🟦 **Square minimap** with a thin black border; addon minimap buttons follow the square edge.
- ✅ **Hide completed achievements** by default.
- 🖋️ **Custom damage text font** and 🖱️ **cursor shake highlight**.
- **Raise damage numbers** — `/sqol damageheight` raises the starting height of normal and critical hits on clients with both height settings. This changes game settings that can persist when the addon is disabled. Toggle it off before removing the addon to restore your previous values. The position relative to the nameplate depends on the camera and target.

## Classic clients

The quest sounds and most features work everywhere. A few need Retail-only parts of the UI and are simply left out of the options in the Classic clients: Smart Quest Radar, nameplate objective counts, auto-track, the range icon, the square minimap, combat banter, equip upgrade offers, moving the floating text, buff thanks, the Characters Summary and the colored counts in the quest tracker. Classic Era and Anniversary also have no achievements or group finder, so those two features are only in Mists of Pandaria Classic.

## Settings

Choose a category on the left. The window remembers its position and the last category you selected, even after a reload or a change of language. Only categories and options supported by your client appear. If a page needs more room, use the mouse wheel or drag the scrollbar. The shortcuts at the bottom stay visible.

On Retail and WoW Forever, the shortcuts open **Characters Summary**, **Move floating text** and **Adventure Recap**. Classic clients offer **Adventure Recap**. In either summary, choose **Back to settings** to return to the same category and scroll position. Escape or the close button closes the window.

Open the options window from:
- 🧩 a **LibDataBroker display** such as Bazooka or Titan Panel,
- 📋 the **addon compartment** menu by the minimap,
- 🗺️ the optional **minimap button** (`/sqol minimap`), or
- 💬 `/sqol config`.

**Esc → Options → AddOns → SMoRG's QoL** has a button that opens the same window, and every option has a chat command. Type `/sqol help` for the full list.

## Translations

The addon follows your game language: English, German, French, Spanish, Brazilian Portuguese, Italian, Russian, Korean, and Simplified and Traditional Chinese. The voice lines are always in English.

⚠️ The translations have not been checked by native speakers yet. If something reads oddly, please suggest a better wording on [CurseForge](https://www.curseforge.com/wow/addons/smorgs-qol) or [GitHub](https://github.com/SMoRG75/SMoRGsQoL/issues).

## Contributors

- **[SMoRG75](https://github.com/SMoRG75)** created and maintains the addon, leads its design and tests it in game.
- **[OpenAI Codex](https://github.com/codex)** contributed to version 2.0.0 as an AI coding assistant, helping build the new interface, write automated tests and prepare the release.

## Support

SMoRG's QoL is free and always will be. If you'd like to say thanks, you can sponsor it on [GitHub Sponsors](https://github.com/sponsors/SMoRG75). Bug reports and ideas are just as welcome on [CurseForge](https://www.curseforge.com/wow/addons/smorgs-qol) or [GitHub](https://github.com/SMoRG75/SMoRGsQoL/issues).
