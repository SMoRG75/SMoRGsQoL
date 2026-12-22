# Changelog

## [2.0.1] - 2026-12-22

### Fixed

- **Thank players who buff you** in WoW Forever now recognizes a refreshed buff when its expiration time increases and the game identifies the caster.
- Multiple buffs from the same player queue just one thank-you. The five-minute cooldown starts when the chat call succeeds. An expired or blocked message leaves you free to thank that player for the next buff.

### Changed

- `/sqol dbg` now explains why a buff was skipped or a queued thank-you was dropped.

## [2.0.0] - 2026-12-20

**Restart the game after updating.** A full restart loads the new Lua files and artwork. Your saved settings, character list and session history carry over.

### Added

- **Dark UI** brings 15 independent options to Retail and WoW Forever. Open `/sqol config` and select **Dark UI**. All 15 options are off by default. Choose any combination and keep your Blizzard Edit Mode layout. Changes made in combat take effect when combat ends.
  - **Unit frames** cover the player and target, pet, party, raid, bosses and arena opponents. The new style uses square portraits, muted health colors and slim resource bars. Elite and rare targets keep Blizzard's dragons.
  - **Bars & menus** includes action bars, cast bars, the bag bar, the micro menu and XP and reputation bars.
  - **Tracking & icons** includes the quest tracker, Blizzard's damage meter, the minimap header and buff borders. The minimap header works with round and square maps.
- **Raise damage numbers** starts normal and critical damage numbers higher above enemies on supported clients. Use `/sqol damageheight` to toggle it. Turn it off before removing the addon to restore your previous game settings.

### Changed

- The **Settings** window opens to the last category you selected. Longer labels wrap, and shortcuts stay visible while you scroll. Each client shows the settings it supports.
- **Characters Summary** and **Adventure Recap** share the new settings window's look. **Back to settings** returns you to the same category and scroll position. Characters Summary remains available on Retail and WoW Forever.

### Fixed

- When the game restricts access to some tooltip data, quest progress and Smart Quest Radar can still show the objectives they can read.
- Player stats, party levels, range indicators and minimap updates now skip restricted values. This also fixes a WoW Forever error when positioning names on unit frames.

## [1.11.2] - 2026-12-13

### Fixed

- **Offer to equip upgrades** checks the item again when you click **Yes**. If you have already equipped something better or Pawn no longer recommends the item, the offer closes without equipping it.
- **Reset** restores Blizzard's information messages, damage text font and other active UI settings immediately when you use `/sqol reset`.
- **Smart Quest Radar** distinguishes group members who share your first name by checking surnames on WoW Forever and realm names in cross-realm groups.
- **Thank players who buff you** drops queued thanks if you are in combat or inside an instance when you press a key.
- **Characters Summary** shows the second primary profession even if the first slot is empty.

## [1.11.1] - 2026-12-08

### Fixed

- **Characters Summary** — on WoW Forever, characters are listed with their surname even when the game's setting to show your surname is off. Each character picks up its surname the next time you log in on it.
- **Smart Quest Radar** — in a group on WoW Forever, your own quest progress is shown again. The tooltip lists your progress under your name and surname, which the radar did not recognize as you.

## [1.11.0] - 2026-12-02

### Added

- **Characters Summary** — the **Characters Summary** button in the options window, or `/sqol chars` (`characters`, `rested`), opens a list of every character on the account: faction, level, its two primary professions with their skill, its gold (with the Alliance and Horde totals at the bottom), rested XP as a share of a level, a zzz when it rests in an inn or city, how long until the rest is full, and when it was last played. Each character saves itself when you log in, as its XP changes and when you log out; for the others the window estimates the rest built up since (5% of a level per 8 hours in an inn or city, a quarter of that elsewhere, up to one and a half levels). Characters at max level are listed last. Right-click a character to forget it. Retail and WoW Forever.

After updating, **restart the game** (a `/reload` is not enough), because this release adds a new file.

## [1.10.0] - 2026-12-01

### Added

- **Thank players who buff you** — in the open world, an emote line thanks another player who buffs you ("thx for the buff, Name!"). The game only lets a key press send chat, so the line goes out on your next key press, such as when you walk on, and is dropped if you press no key within a minute. Never in combat, dungeons, raids, battlegrounds or other instances, and each player is thanked at most once every 5 minutes. Only players the game can name are thanked: your target, a group member or someone whose nameplate is shown. WoW Forever only. Toggle under **Group** or with `/sqol thank` (`ty`). Off by default.
- **Move the floating text** — the **Move floating text** button in the options window, or `/sqol movetext` (`mt`), shows a bar where the floating reputation, skill and combat banter text starts. Drag it anywhere, then click **Okay** to lock it. Right-click the bar or type `/sqol movetext reset` to put the text back above your character. Retail and WoW Forever.
- **Offer to equip upgrades** — when armor or a weapon that is an upgrade over what you wear lands in your bags (loot, quest rewards, mail, vendors), a small window asks whether to equip it: **Yes** equips it, **No** closes the window. With [Pawn](https://www.curseforge.com/wow/addons/pawn) installed, Pawn decides what is an upgrade and the window shows its `+21% upgrade for Elemental`. Without Pawn, an upgrade has a higher item level, or at the same item level more armor or damage per second; a weapon only replaces one of the same kind, armor never goes down an armor type, and trinkets are left out. Only items you can wear now are offered. The window waits until combat ends, and bind-on-equip items say so; the game then asks you to confirm before the item becomes soulbound. Items from the bank are never offered. Retail and WoW Forever. Toggle under **Character** or with `/sqol upgrade` (`ug`). Off by default.

### Changed

- Updated for WoW 12.1.7 (Retail interface `120107`).
- **Square minimap** — in WoW Forever, the day/night indicator (the sun/moon) sits on the top right corner of the map, like addon buttons do, instead of just inside it.
- **Unit frame names** — in WoW Forever, the names on the player, target and focus frames sit in the middle of their name boxes instead of a little below.
- **Colored XP/reputation numbers** — the XP bar now also shows the percentage left, like the reputation bar, and your rested XP with its share of the level (`XP: 4122/11400 · 63.8% left · Rested 5700 (50%)`). Rested XP is Retail and WoW Forever only.

### Fixed

- **Smart Quest Radar** now shows your own progress when you're in a group. Before, it skipped everything listed after the first player name in the tooltip, and that is usually your own name, so your progress was hidden too. Party members' progress is still left out.
- **Square minimap** — minimap buttons that addons place themselves while loading (such as WhisperMessenger's) keep the spot you dragged them to on the square map after a `/reload` or login. Before, they briefly saw a round map and landed on the round ring inside the corner.

After updating, **restart the game** (a `/reload` is not enough), because this release adds new files.

## [1.9.0] - 2026-11-14

### Added

- **Floating combat banter** — just for fun: floating text near your character, where the reputation gains float, says **FIGHT** when combat starts, then **GG** when you win, **PHEW CLOSE** when combat ends while a living enemy is still targeted (you got away), or **NEXT TIME** when you die. Retail and WoW Forever only. Toggle under **Reputation & XP** or with `/sqol fight` (`gg`). Off by default.

### Changed

- **Floating reputation and skill gains** show up to six lines at once, instead of three. A quest that gives reputation with five factions now shows every gain. When even more arrive at once, the oldest line makes room.

### Fixed

- **Mark new WoW Forever quests**: when you accepted a new WoW Forever quest, the blue star in the objective tracker grew until it covered the whole screen. It now stays small.

## [1.8.0] - 2026-11-14

### Added

- **Square minimap** — makes the minimap square, with a thin black border in place of Blizzard's round frame. Minimap buttons from addons that use LibDBIcon line up along the square edge. In WoW Forever the day/night indicator moves into the top right corner. If Retail switches to its separate instance map, that map turns square too. Turning the option off brings the round minimap back right away. Retail and WoW Forever only. Toggle under **Interface** or with `/sqol squareminimap` (`sqm`). Off by default.

## [1.7.0] - 2026-11-08

### Added

- **Mark new WoW Forever quests** — a small blue star on the quest icon of quests that are new in WoW Forever (not in the original game): in the quest giver's quest list, next to the title of the quest text, on the quest buttons in the quest log and the objective tracker and on the world map's quest pins (quests you can pick up and quests in your log), whose tooltips also say *New in WoW Forever*. (The `!` above a quest giver in the game world is drawn by the game itself, so addons can't mark it.) New quests are recognized by their quest ID (80000 and up; the original quests are far below). WoW Forever only. Toggle under **Quests** or with `/sqol foreverquests` (`fq`). Off by default.

After updating, **restart the game** (a `/reload` is not enough), because this release adds a new file.

## [1.6.0] - 2026-11-08

### Added

- **Floating skill gains** — when a profession or weapon skill goes up, it floats up near the character the same way as reputation gains, in blue with the new level and cap, e.g. `+1 Staves (18/20)` (the cap shows where the client reports it: every skill in Classic and WoW Forever, professions in Retail). Toggle under **Reputation & XP** or with `/sqol skilltext` (`sk`); `/sqol skilltexttest` previews it. Off by default.

After updating, **restart the game** (a `/reload` is not enough), because this release adds a new file.

## [1.5.2] - 2026-11-07

### Fixed

- **Smart Quest Radar** and **nameplate objective counts** now show with nameplate addons that replace Blizzard's nameplates, such as Platynator. Before, they stayed hidden on those nameplates.
- The range icon and distance no longer overlap the unit's name on those nameplates.

## [1.5.1] - 2026-11-01

### Changed

- **Esc → Options → AddOns → SMoRG's QoL** now holds a single button that opens the options window, instead of a second copy of every option, so every route leads to the same window. Right-clicking the LibDataBroker launcher, the minimap button or the addon compartment entry now opens the window too, and the window no longer has a **Blizzard Settings** button.
- The options window is wider, so long labels such as **Quest automation override key** fit, and every section heading has an icon.

## [1.5.0] - 2026-10-27

### Added

- **Colorful unit tooltips** — players' names, specs, the tooltip border and the health bar in their class color (reaction colors for NPCs), the guild in green as `<Guild>`, the level in the difficulty color you know from the target frame, and Horde in red or Alliance in blue, with the health on the health bar (e.g. `18.8K / 23.8K (79%)`). Toggle under **Interface** or with `/sqol tooltipcolor` (`tc`). Off by default.
- **Quest automation** — accepts and turns in quests at quest givers, like Leatrix Plus' *Automate quests*, in every client. Separate options under **Quests** for regular, daily and weekly quests and for turn-ins (`/sqol questaccept`, `questdaily`, `questweekly`, `questturnin`), all off by default. Holding the override key (SHIFT, ALT, CONTROL or CMD, `/sqol questkey`) pauses it; with **Require override key for quest automation** (`/sqol questrequirekey`) quests are only automated while you hold it. Never picks between several rewards, never hands in money, currency or items that aren't quest items, skips quests shared by other players and quests that flag you for PvP, pauses in combat inside instances, and only clicks quest lines in gossip, never gossip options.
- **Wowhead links** — like Leatrix Plus' *Show Wowhead links*: a copyable Wowhead link for the quest in the quest log (on the world map in Retail and WoW Forever, in place of the quest log title in Classic) and for the achievement you open. Toggle under **Interface** or with `/sqol wowhead` (`wh`). Off by default.
- **Show web link** key binding (**Key Bindings > SMoRG's QoL**, no default key) — like Leatrix Plus' binding: pops up a copyable link for what the mouse is over, whether the option is on or not. Items, spells, auras, quests, achievements, currencies, NPCs and battle pets go to Wowhead, players to their armory page (Retail), and anything else to a Wowhead search. Links use each client's Wowhead (`wowhead.com/classic`, `/tbc`, `/mop-classic`, `/forever`) in your client's language.

## [1.4.0] - 2026-10-23

### Added

- **Classic Era, Anniversary and Mists of Pandaria Classic** — the addon now runs in the three Classic clients. The objective and quest completion sounds, colored progress messages, Adventure Recap, the item level/speed line, the reputation features, the ready check countdown, party levels, the damage text font and the cursor highlight all work there, and the item level/speed line sits above the name box like in WoW Forever.
- Features a Classic client can't support are left out of the options window, the Settings page and `/sqol`, and are switched off if they were on: auto-track, Smart Quest Radar, nameplate objective counts and the range icon in all three, and **Hide completed achievements** and the queue pop countdown in Classic Era and Anniversary. The tooltip target line and the XP/reputation colors are offered where the client supports them.

### Fixed

- **WoW Forever:** the range distance for hunters read `< 5 yd` at any range. It now shows the real range at shooting distance, e.g. `8-35 yd`, and out of combat `> 35 yd` with the icon when the target is too far. Far away in combat it can still read `< 5 yd`, because the client reports Raptor Strike in range at any distance and blocks the check that rules it out.
- The range distance also uses the minimum range of the abilities that reach, so a target you can only hit with an 8-yard minimum range ability is shown as at least 8 yards away.

## [1.3.0] - 2026-10-20

### Added

- **Smart Quest Radar** — a quest icon and up to three unfinished objective counts on one line above the nameplates of units you still need for your quests (e.g. `2/8 · 1/5`), with `+N` for more. It reads the quest lines in the unit's tooltip and only marks a unit when they match your own active, unfinished objectives; your party's progress and data the client keeps hidden are skipped. Replaces the plain nameplate counts while it is on and uses the **Color quest progress** colors. Toggle under **Quests** or with `/sqol radar` (`qr`). Off by default.
- **Adventure Recap** — a movable window with this session's completed quests, world quests, reputation gained, playtime and most active faction, kept per character. `/reload` continues the session, and the previous session stays available with `/sqol recap last`; `reset` starts the current session over and `test` shows sample data. Enable recording under **Quests** and open the window from the options window or with `/sqol recap`. Off by default and never pops up by itself.
- **Reputation Memory** — save a preferred faction per character with `/sqol repfocus` (`status` shows it, `clear` forgets it). With **Auto-watch reputation gains** and **Return to preferred reputation** on, the reputation bar shows a new gain for a moment and goes back to your faction after 10 seconds without new gains. Picking another faction yourself cancels the return, and it is skipped while the Reputation or Collections panel is open. Off by default.
- All new options and messages are translated into every supported client language.

### Changed

- **WoW Forever:** the item level/speed line sits above your name like on Retail, right-aligned with the bars, and keeps its place when you change the player frame's size in Edit Mode.
- **WoW Forever:** with **Color XP/reputation numbers** on, the XP and reputation text stays visible. WoW Forever has no setting for it, so it used to show only on mouseover or with the Character window open.

### Fixed

- Auto-watch reputation ignores reputation losses and messages the client keeps hidden, and a faction you discover for the first time no longer counts as a gain.
- Auto-watch no longer rescans over and over when a reputation header changes during a scan, and collapsed headers in the Reputation panel are restored afterwards.

After updating, **restart the game** (a `/reload` is not enough), because this release adds new files.

## [1.2.1] - 2026-10-14

### Changed

- Updated for WoW 12.1.5 (Retail interface `120105`).
- **New addon icon** — a simple quest scroll with a green check replaces the old landscape picture, so the icon is recognizable at the small sizes it is shown in: the AddOns list, the minimap button, the options window and LibDataBroker displays.
- The tooltip for **Custom damage text font** and the options window now say that the font only changes after a game client restart.

## [1.2.0] - 2026-10-10

### Added

- SMoRG's QoL is now also available on **Wago Addons**, **WoWInterface** and **GitHub Releases**, so addon managers such as WowUp can install and update it from there.
- **Translations** — the addon now speaks German, French, Spanish (Spain and Latin America), Brazilian Portuguese, Italian, Russian, Korean and Simplified and Traditional Chinese: the options window, Blizzard's Settings page, tooltips, chat messages, `/sqol help`, the launcher tooltip and on-screen text (item level/speed line, range in meters or 码/碼, tooltip target, floating reputation gains). The addon description in the in-game AddOns list is translated too. The quest voice lines stay in English, and slash commands are the same in every language. **The translations have not been checked by native speakers yet**, so corrections are very welcome on CurseForge or GitHub.

### Changed

- `/sqol`, `/sqol help` and the login splash now use the same names as the options window, list every option, and show aliases next to each command (e.g. `/sqol autotrack (at)`). Toggling a feature prints its name and the new state, e.g. `Show party member levels: ON`.
- Long option names are cut off with "..." in the options window instead of running past the column; the tooltip shows the full name.

### Fixed

- Floating reputation gains and auto-watch reputation now work on non-English clients. Reputation messages are read with Blizzard's own localized templates instead of English text patterns.

After updating, **restart the game** (a `/reload` is not enough), because this release adds new files.

## [1.1.0] - 2026-09-26

### Added

- WoW Forever support: the TOC now lists interface `16001` alongside Retail `120100`.
- **Color quest progress** now also colors the current count of each objective in the objective tracker (for example, the `1` in `1/5 Boar Pelt`), for quests, campaign quests, world quests and bonus objectives. Finished objectives keep a green count while Blizzard grays them out. The rest of the line keeps Blizzard's color, and turning the option off restores the plain text.
- Added a standalone **options window** with all settings grouped into sections (Quests, Character, Reputation & XP, Group, Interface, Advanced). Open it with `/sqol config` (`options`), from the addon compartment menu, from LibDataBroker displays such as Bazooka or Titan Panel, or from the optional minimap button. Left-click opens the window, right-click Blizzard's Settings page. The window, the Settings page and the slash commands stay in sync.
- Added an optional **range icon and distance** (`/sqol range` or `/sqol rng`) on the target's nameplate, where Blizzard's soft target sword icon sits (next to the target frame portrait when there is no nameplate): the distance to an attackable target in yards (`< 5 yd`, `8-30 yd`, `> 40 yd`, worked out from the ranges of the abilities on your action bars), and a pulsing icon when none of your offensive abilities can reach it. It uses the action buttons' own range check, so it follows forms and bonus bars. While enabled, Blizzard's soft target sword icon (`SoftTargetIconEnemy`) is turned off, and it is turned back on when the feature is disabled. Disabled by default.
- Added an optional **minimap button** (`/sqol minimap` or `/sqol mm`), disabled by default.
- Blizzard's Settings page now groups the options under the same section headers.
- Added optional **Show target in unit tooltips** (`/sqol tooltiptarget` or `/sqol tt`): a `Target:` line in unit tooltips showing who the unit is targeting, class-colored for players, reaction-colored for NPCs and a red `You` when it is you. The line updates while you hover. Disabled by default; skipped when the client hides the unit's data (secret values).

### Changed

- The PlayerFrame item level/speed line now sits just above the name and level on Retail, so it no longer overlaps long names, druid mana or class resources. On WoW Forever it sits under the health/mana bars.
- Nameplate objective counts now sit just above the unit name when Blizzard's nameplate style shows the name above the health bar, instead of overlapping it. With the name inside the health bar, the position is unchanged.
- **Hide completed achievements** is hidden from the options and shown as `N/A` in `/sqol` output on clients without `Blizzard_AchievementUI` (such as WoW Forever, which uses the Legacy system instead of achievements). `/sqol ha` explains that the option is unavailable there.

### Developer notes

- Embeds LibStub, CallbackHandler-1.0, LibDataBroker-1.1 and LibDBIcon-1.0 under `Libs/`. The TOC loads new files, so a full client restart is needed after updating (a `/reload` is not enough).
- All options are defined once in `SQOL.OptionSections` (`Options.lua`); the Settings page and the options window are both built from it.
- The smoke test now also covers tracker count colors, nameplate count anchoring, the tooltip target line, the launcher, minimap button, options window, and the range icon, distance and soft target icon handling.

## [1.0.24] - 2026-09-06

### Added

- Reputation bar text now appends the percentage remaining and current standing after the total when XP/reputation number colors are enabled (for example, `4995 / 6000 · 16.8% left · Friendly`).
- Added optional **Floating reputation gains** (`/sqol reptext` or `/sqol rt`): simple green text near the character that rises and fades out. Independent of RepWatch and disabled by default. `/sqol reptexttest` previews the display. Uses English reputation gain messages, including kills, quests and account-wide (`Your Warband's reputation with …`) gains.
- Added **Color XP/reputation numbers** (`/sqol barcolor` or `/sqol bc`). The current number on Blizzard's standard XP and reputation bars changes from red through yellow to green as progress increases. Labels and maximum values stay white, and the text gains an outline for readability. Bar textures and colors are unchanged.
- XP/reputation number colors have their own setting, independent of **Color quest progress**, and are disabled by default.

### Changed

- Split the PlayerFrame item level and movement speed display into two independent settings: **Show item level on PlayerFrame** and **Show movement speed on PlayerFrame**. Enable either value alone, both on the same line, or neither.
- `/sqol ilvl` and `/sqol stats` now toggle only item level. `/sqol speed` and `/sqol spd` toggle movement speed separately.
- Existing combined item level/speed preferences are migrated to both new settings on first load, preserving the previous display. Existing values for the new settings are kept.
- Organized the implementation into shared core, visual tweaks, quest progress, player stats, party levels, reputation and countdown modules. Settings, commands and event routing remain in the main controller.

### Developer validation

- Added a standalone smoke test that loads the actual TOC file order and exercises initialization, commands, option changes, events, deferred callbacks and reset using mocked WoW objects.

## [1.0.23] - 2026-08-24

### Fixed
- Fixed a taint error ("Attempt to access forbidden object") spammed when nameplates appeared. The party-level hook on `CompactUnitFrame_UpdateName` also fires for nameplates (forbidden frames), and touching them threw. It now bails out early on forbidden frames and never touches nameplate frames.

## [1.0.22] - 2026-08-01

### Added
- Added a small level label for every party member on both the default frames and raid-style (CompactUnitFrame) party frames. The feature is enabled by default, applies only to party frames (not raid or arena frames), and can be toggled with `/SQOL partylevel` (`pl`) or the settings panel.

## [1.0.21] - 2026-07-20

### Added
- Added a countdown timer on the group finder queue pop showing how long is left to accept (40 seconds). Toggle with `/SQOL lfgtimer` (`lfg`) or the settings panel.
- Added `/SQOL rctest` and `/SQOL lfgtest` to preview either countdown without a group or a queue.

### Fixed
- The ready check countdown is no longer invisible when you start the ready check yourself. It was drawn inside `ReadyCheckFrame`, which Blizzard never shows to the initiator; it now lives on its own frame and moves to the top of the screen when there is no popup to sit under.

## [1.0.20] - 2026-07-13

### Added
- Added a live countdown timer on the ready check popup showing how many seconds are left before it expires (turns red in the last 5 seconds). Toggle with `/SQOL readycheck` (`rc`) or the settings panel.

## [1.0.19] - 2026-07-08

### Added
- Show colorized progress messages for scenario weighted-progress bars (e.g. Void Incursion's "Defending Stillwhisper"), which live outside the quest system and were previously never reported.

## [1.0.18] - 2026-07-05

### Fixed
- RepWatch no longer rescans on UPDATE_FACTION while the Reputation panel is open, so clicking an expansion header to collapse/expand it no longer makes the list jump.

## [1.0.17] - 2026-07-04

### Fixed
- Show colorized progress messages for progress-bar quest objectives (e.g. "Umbral Attuning Shard charged"), using the objective's own label and avoiding a duplicated percentage.

## [1.0.16] - 2026-06-14

### Added
- Added a separate sound when an individual quest objective is completed.
- Added selectable Horde (Peon) and Alliance (Human worker) quest sound profiles.

### Fixed
- Reset quest completion tracking when a quest is accepted even if auto-track is disabled.

## [1.0.15] - 2026-05-05

### Fixed
- Kept quest completion sound and chat alerts limited to when a quest becomes ready to turn in.

## [1.0.14] - 2026-04-24

### Fixed
- Fixed PlayerFrame speed display errors caused by WoW 12.0 secret movement speed values.

## [1.0.13] - 2026-04-02

### Fixed
- Fixed 'msg' a secret string value tainted

## [1.0.11] - 2026-01-29

### Fixed
- Better nameplate objective handling

## [1.0.10] - 2026-01-08

### Fixed
- RepWatch preserves collapsed reputation headers instead of forcing the list open.
- RepWatch verifies the watched faction actually changed and falls back to legacy index switching when needed.

## [1.0.9] - 2026-01-07

### Fixed
- RepWatch now refreshes faction counts after expanding headers, so watched reputation switches reliably on gains.

## [1.0.8] - 2026-01-04

### Changed
- Progress for 100-based objectives now displays as a percent (e.g., 45% instead of 45/100).

## [1.0.7] - 2026-01-02

### Added
- Optional cursor shake highlight to help locate the mouse cursor during combat.
- Debug command to flash the cursor ring on demand (`/sqol cursorflash`).

## [1.0.6] - 2026-01-02

### Added
- Optional nameplate objective counts (e.g., 0/10) with tooltip/progress-bar fallbacks.

### Fixed
- Tooltip-based progress ignores threat lines to prevent false 100/100 displays.

## [1.0.5] - 2026-01-01

### Changed
- Updated `.toc` metadata (clean Notes, proper fields, removed unrelated CurseForge links).
- Added `README.md` and `CHANGELOG.md` for CurseForge / repository presentation.

## [1.0.0] - 2025-12-30

### Added
- Quest completion alert with sound + chat message when a quest is ready to turn in (or done for bonus/world quests).
- Debug tracking toggle and reset command (`/sqol debugtrack`, `/sqol reset`).
