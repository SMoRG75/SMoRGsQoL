# TODO

## Mørkt udseende — afprøvning i spillet

De mørke udseender under **Interface** og **Reputation & XP** er slået fra som standard. Brug Blizzards egne rammer uden andre addons, der erstatter dem.

- [x] Brugeren har bekræftet i spillet, at den mørke spilleramme viser Zzz ved hvile og de krydsede sværd i kamp.
- [x] Retail — brugeren har bekræftet i spillet, at den tredje bjælke sidder korrekt i den mørke spilleramme på både Shaman og Druid.
- [ ] Kontrollér i spillet, at layoutet tilpasses efter formskift og `/reload`, og at Mage stadig kun har én ressourcebjælke. Afprøv også den ekstra bjælke i Forever, hvor den er tilgængelig.
- [x] WoW Forever — brugeren har bekræftet udseendet af unitframes, actionbars, quest tracker og damage meter med billeder den 18. december 2026.
- [x] WoW Forever — brugeren har den 18. december 2026 godkendt udseendet af XP- og reputation-bjælkerne med centreret tekst og farvede tal.
- [x] Brugeren har bekræftet i spillet, at XP- og reputation-bjælkerne forbliver mørke efter `/reload`. Klienten er ikke angivet.
- [ ] Retail — kontrollér de oprindelige fem udseender.
- [x] Brugeren har bekræftet, at castbar, taskebar, mikromenu, targetfarver og løft af skadetal virker. Klienten er ikke angivet.
- [x] Brugeren har godkendt de dæmpede farver på spillerens og målets helbredsbjælker.
- [x] Brugeren har bekræftet i spillet, at Target of Target nu viser den rigtige farve.
- [x] Brugeren har bekræftet i spillet, at Focus og Focus Target viser de rigtige farver.
- [x] Brugeren har bekræftet i spillet, at party frames viser de rigtige klassefarver.
- [x] Brugeren har bekræftet i spillet, at raid frames viser de rigtige klassefarver.
- [x] Brugeren har bekræftet i spillet, at kæledyrets ramme ser ud som ønsket.
- [x] Brugeren har bekræftet i spillet, at bossrammer og boss-castbars ser ud som ønsket.
- [x] Brugeren har bekræftet i spillet, at arenarammer og arena-castbars ser ud som ønsket.
- [ ] Forever og Retail — prøv `/sqol darkarena` i en arenakamp. Kontrollér klassefarver, forberedelse, stealth, fokus ved højreklik, PvP-indikatorer, genindlæsning og uafhængig deaktivering.
- [ ] Forever og Retail — prøv `/sqol darkcast` på arenamodstandere med og uden mørke arenarammer. Kontrollér placering, tekst og skjold ved casts, der ikke kan afbrydes.
- [ ] Forever og Retail — prøv `/sqol darkboss` i en kamp med flere bosser. Kontrollér navne, portrætter, farver, helbred, ressourcer, castbars, raidmarkører, klik, faseskift og `/reload`.
- [ ] Forever og Retail — kontrollér med `/sqol darkcast`, at bossers castbars er mørke både ved siden af og under rammerne. Prøv med og uden `/sqol darkboss`, og kontrollér skjoldet ved casts, der ikke kan afbrydes.
- [ ] Forever og Retail — prøv `/sqol darkpet` ved tilkaldelse, skift og afsked med kæledyret. Kontrollér opdatering af helbred, ressource og buffs samt klik, kamp, køretøjer og `/reload`.
- [ ] Forever og Retail — prøv `/sqol darkraid` med samlede og opdelte raidgrupper. Kontrollér rolleikoner, healing, gruppeskift, `/reload` og deaktivering uafhængigt af party frames.
- [ ] Forever og Retail — kontrollér klik, rolleikoner, buffs, indkommende healing, gruppeskift, `/reload` og deaktivering af `/sqol darkparty` i begge gruppelayouts.
- [ ] Kontrollér i spillet, at Target of Target skifter farve, når målet vælger en NPC. Skiftet er dækket af Lua-testen.
- [ ] Begge klienter — prøv castbar med Smite, kanalisering og afbrydelse. Kontrollér tasker, tæller og mikromenu i Edit Mode og efter deaktivering.
- [ ] Begge klienter — sammenlign targets helbredsbjælke med en spillers klassefarve og venlige, neutrale og fjendtlige NPC'ers navneplader.
- [ ] Begge klienter — prøv `/sqol damageheight` på normale og kritiske træffere, efter `/reload` og ved deaktivering.
- [ ] Begge klienter — kontrollér opdatering af rested XP og skift mellem XP, reputation og andre bjælker.
- [x] WoW Forever — brugeren har bekræftet, at rettelsen af kampmarkeringen, målets ressourcebjælke og portrættet på målets mål virker.
- [ ] Retail — prøv Dark unit frames i kamp. Kontrollér, at den røde ring, skadetal og navnebaggrund er væk, at ressourcebjælken kun vises nederst på mål med ressourcer, og at den lille ramme viser portrættet.
- [ ] WoW Forever — afprøv klik, menuer, buffs og skift af target/focus i kamp.
- [ ] Retail — afprøv også unitframes med begrænsede kampdata, køretøjer og skift af ressource.
- [ ] Begge klienter — kontrollér actionbars med tomme pladser, genvejstaster, cooldowns og skift af side. Placering og størrelse skal følge Edit Mode.
- [ ] Begge klienter — kontrollér questlisten ved sammenfoldning, nye mål og aflevering samt damage meter med flere spillere, rulning og flere vinduer.
- [ ] Begge klienter — kontrollér hvert valg efter `/reload`, og slå det fra igen. Sammenlign med referencebillederne.

## Nye addon-funktioner — prioriteret plan

- [x] **1. Adventure Recap — udgivet i 1.3.0**
  - Flytbart sessionsvindue med afsluttede quests, world quests, optjent reputation og registreret spilletid.
  - Gemmer den aktuelle og den foregående session pr. karakter; `/reload` fortsætter sessionen.
  - Implementeret i `SessionRecap.lua` og committet på `master` som `12047f8`.
  - Udgivet i [version 1.3.0](CHANGELOG.md#130---2026-10-20) den 20. oktober 2026.
  - `tests/recap.lua` simulerer bl.a. questaflevering, reputation, spilletid, `/reload` og nyt login. Testen består.
  - [x] Afprøvet i Retail og WoW Forever. Brugeren har den 18. december 2026 bekræftet, at funktionstesten er bestået. Tællerne for quests, world quests, reputation og spilletid fungerer. `/reload` bevarer sessionen, og `/sqol recap last` viser den foregående session efter nyt login.

- [x] **2. Smart Reputation Memory — implementeret, afprøvet i Retail**
  - Én foretrukken faction pr. karakter. Auto-watch viser midlertidige reputation-gevinster og vender tilbage efter 10 sekunder uden nye gevinster.
  - Manuelle eller eksterne skift af den viste faction aflyser en ventende tilbagevenden. Valget og en eventuel ventende tilbagevenden overlever `/reload` og nyt login.
  - Valgfri og slået fra som standard; gem faction med `/sqol repfocus`, og aktivér **Return to preferred reputation** sammen med auto-watch.
  - Implementeret i `Reputation.lua` og committet som `d749a34` på `codex/reputation-memory`.
  - Lokal fejlrettelse efter Retail-rapport: skjulte underpaneler måles med `IsVisible()`, og forsinkede faction-skift får en afgrænset bekræftelse. Regressionstests dækker begge fejl; brugeren har bekræftet, at rettelsen virker i Retail.
  - Automatiske tests består.
  - [x] Afprøvet i Retail: brugeren har bekræftet, at tilbagevenden til den foretrukne faction virker efter rettelsen (19. oktober 2026).
  - [x] Afprøvet i WoW Forever: brugeren har bekræftet, at tilbagevenden til den gemte faction virker (20. oktober 2026).

- [x] **3. Smart Quest Radar — implementeret, afprøvet i Retail**
  - Quest-ikon og op til tre uafsluttede mål på én linje over relevante, synlige nameplates; yderligere mål vises som `+N`.
  - Selvstændigt modul i `QuestRadar.lua`, integreret med den eksisterende nameplate-visning og quest-cache i `QuestProgress.lua`.
  - Slået fra som standard; aktivér under **Quests → Smart Quest Radar** eller med `/sqol radar` (`qr`). Erstatter den gamle talvisning, mens radaren er aktiv, og bruger den eksisterende indstilling for progressfarver.
  - Bruger læsbare tooltip-afsnit, der matcher karakterens aktive quests. Færdige mål, gruppemedlemmers afsnit, tvetydige questtitler og utilgængelige data springes over. Ingen scanning efter enheder uden nameplates.
  - På klienter uden tooltip-linjetyper kræves et præcist match med karakterens egen uafsluttede objektivtekst. Dækningen afhænger af klientens data, også under combat.
  - Automatisk dækket af `tests/radar.lua`, den eksisterende integrationstest og sprogtesten. Committet som `1d26b85` på `codex/smart-quest-radar`.
  - [x] Afprøvet i Retail: brugeren har bekræftet, at funktionen er OK (18. oktober 2026).
  - [x] Afprøvet i WoW Forever: brugeren har bekræftet, at radaren virker (20. oktober 2026).

- [x] **4. Samme placering af ilvl og speed i Forever som i Retail**
  - I Forever stod linjen under health/mana-barerne; i Retail står den over navnerækken, højrejusteret.
  - `SQOL.UpdatePlayerFrameIlvlAnchor()` i `PlayerStats.lua` placerer den nu over navneboksen i Forever, højrejusteret med barerne. Offsettet over health-baren følger Edit Modes Frame Size, og linjen flyttes, når PlayerFrame skifter skala.
  - [x] Afprøvet i WoW Forever ved 100 % og 200 %: brugeren har bekræftet, at det ser pænt ud (20. oktober 2026).

- [x] **5. Vis altid XP- og reputation-teksten i Forever**
  - Forever har ingen indstilling for CVar'en `xpBarText`, så Blizzard viste kun teksten ved hover, eller mens Character-vinduet var åbent.
  - `StatusBarProgress.lua` hooker `UpdateTextVisibility` og holder teksten synlig i Forever, når **Color XP/reputation numbers** er slået til. Retail følger stadig Blizzards indstilling.
  - Dækket af `tests/smoke.lua`.
  - [x] Afprøvet i WoW Forever: brugeren har bekræftet, at teksten altid vises (20. oktober 2026).

## Tidligere opgaver — afsluttet

- [x] **Beskyttede værdier i WoW (secret values) — 19. december 2026**
  - `fef8301` retter fejlen i WoW Forever, hvor `PlayerStats.lua` sammenlignede en beskyttet Y-værdi fra `GetPoint()`. Kun navnet med den utilgængelige placering springes over.
  - `4ceb65d` sikrer questvisning, grupperammer, Dark UI, spillerstatistik, rækkevidde og minimap. Den almindelige questtæller og Smart Quest Radar deler `SQOL.CanUseTable()` i `Core.lua`. En beskyttet tooltipkolonne forhindrer ikke længere tælleren i at vise læsbar fremdrift.
  - Brugeren har bekræftet begge rettelser. Alle otte Lua-testfiler bestod via WSL. De 12 fejlsituationer blev efterprøvet i simulering. De særskilte klientprøver ovenfor står fortsat åbne.

- [x] **1. Fix placering af ilvl og speed i WoW Forever**
  - `SQOL.UpdatePlayerFrameIlvlAnchor()` i `PlayerStats.lua:218` er lavet til Retail-PlayerFrame; Forever har et andet layout.
  - Brug `SQOL.IsForever` (`Core.lua:15`) til at vælge egne anchors/offsets for ilvl og speed.

- [x] **2. Flot brugergrænseflade i addon-options**
  - Selvstændigt popup-vindue (`OptionsPopup.lua`) med sektioner, åbnes fra LDB-launcher (Bazooka), Addon Compartment, valgfri minimap-knap og `/sqol config`.
  - Alle klik åbner popuppen. Blizzards Settings-side (AddOns) har kun én knap, der åbner popuppen, så alle ender samme sted.
  - Fælles option-liste (`SQOL.OptionSections` i `Options.lua`) bruges af popup, launcher og slash-kommandoer.
  - Skal virke både i Retail og Forever.

- [x] **3. Ikon når target er uden for rækkevidde**
  - Vis et ikon, når våben eller spell ikke kan nå den aktuelle NPC.
  - `RangeIndicator.lua`: ikon til højre for target-portrættet, når ingen offensive evner på de synlige action bars rækker (`C_ActionBar.IsActionInRange`, ikke secret i 12.x).
  - `IsItemInRange`/`CheckInteractDistance` er begrænset mod fjender i combat og bruges ikke.

- [x] **4. Farv det første tal i quest-tracker-objectives**
  - Farv `cur` i `cur/total` med `SQOL.GetProgressColor` (`QuestProgress.lua:6`), så 1/5 bliver rødt og 5/5 grønt.
  - Gælder også færdige objectives, som standard-UI'et ellers gråer/skjuler.

- [x] **5. Vis target i HUD-tooltip**
  - Tilføj en linje med unit'ens target ("Target: <navn>") i tooltip, klassefarvet, og "You" hvis det er dig.

- [x] **6. Centrér quest-tallene over nameplates og flyt dem lidt højere op**
  - "2/14" står i dag til venstre for midten og overlapper navnet (fx "Frostmane Troll Whelp").
  - Placeres i `SQOL_NameplateObjectives_GetText` (`QuestProgress.lua:1236`): `SetPoint("BOTTOM", anchor, "TOP", 0, 15)` mod health-bar-ankeret fra `SQOL_NameplateObjectives_GetAnchor`.
  - Centrér over hele nameplaten/health-baren, og læg teksten over navnet i stedet for oven i det.
