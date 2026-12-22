# TODO

## Tak for buffs i WoW Forever

- [x] `tests/smoke.lua` simulerer nye og fornyede buffs, uændret udløbstid, ukendt afsender, beskyttede værdier, dubletter, udløbne beskeder, afvist chat og fem minutters ventetid fra afsendelsen.
- [x] WoW Forever — brugeren har bekræftet, at funktionen til at takke for buffs virker korrekt i spillet.

## Dark UI og indstillinger — én opgave pr. chat

Vælg ét nummer i en ny chat. Brug billederne som reference for det nuværende udseende. Opdatér det valgte punkt med resultatet og eventuelle åbne klientprøver. Gem indstillingsvinduet til sidst, så det også dækker ændringerne fra punkt 1–9.

Start en ny chat med fx *“Læs AGENTS.md og TODO.md. Arbejd kun med punkt 1 under Dark UI og indstillinger. Åbn de tilknyttede billeder.”*

- [x] **1. Firkantede portrætter og drager på elite- og rare-mål**
  - [x] `DarkUnits.lua` slår Blizzards runde maske fra på spiller- og målportrættet. Målrammen bruger klientens egen drage til elite, rare og rare elite. I Retail får rare samme sølvdrage som rare elite.
  - [x] `tests/darkui.lua` simulerer portrætter, målskift, ændret klassifikation, beskyttede værdier, genindlæsning og deaktivering.
  - [x] Brugeren har godkendt resultatet i spillet. Skærmbilledet viser firkantede spiller- og målportrætter og sølvdragen ved målet. De enkelte målskift, `/reload` og deaktivering er ikke bekræftet særskilt for begge klienter.
  - Se [de mørke rammer](output/dark-ui/01-party.png) og [Blizzards elitedrage](output/dark-ui/02-elite.png).

- [x] **2. Klassefarve på Target of Target i en gruppe**
  - Før rettelsen havde [Leopold en grå bjælke i gruppen](output/dark-ui/01-party.png), mens [klassefarven virkede i solo](output/dark-ui/04-solo.png).
  - [x] `DarkUnits.lua` opdaterer den lille ramme ved gruppeændringer. Ved beskyttet klasse bruges Blizzards farve direkte. Hvis farven mangler, bruges klassefarven fra en bekræftet spiller i gruppen. Uden en sikker farve forbliver bjælken sølvgrå.
  - [x] `tests/darkui.lua` simulerer gruppeskift, skift mellem to spillere og en NPC med samme primære mål, beskyttede værdier, genindlæsning og deaktivering.
  - [x] Brugeren har bekræftet i spillet, at klassefarven virker i en gruppe. Klient og enkelte testscenarier er ikke angivet.

- [x] **3. Centrér kampsværdene i spillerammen**
  - [x] `DarkUnits.lua` centrerer [de krydsede sværd](output/dark-ui/03-combat.png) i mellemrummet mellem navn og procent. Teksten bliver på samme linje i og uden for kamp. Ressourcebjælkerne og Zzz beholder deres placering.
  - [x] `tests/darkui.lua` simulerer kamp, normal tilstand, hvile, lange navne, skift i antal procentcifre, én og to ressourcebjælker, genindlæsning, beskyttede værdier og gendannelse ved deaktivering.
  - [x] Brugeren har godkendt placeringen i spillet og bekræftet, at den virker. Den afprøvede klient og de enkelte skift mellem tilstande, `/reload` og deaktivering er ikke bekræftet særskilt.

- [x] **4. Tilpas portrættet på Target of Target**
  - Før rettelsen stak portrættet ud over kanten både [solo](output/dark-ui/04-solo.png) og [i en gruppe](output/dark-ui/01-party.png).
  - [x] `DarkUnits.lua` skjuler laget med Blizzards større portræt, mens den mørke ramme er aktiv. Det lille portræt følger stadig rammens højde og maske. Klassefarverne fra punkt 2 er uændrede.
  - [x] `tests/darkui.lua` simulerer portræt og klassefarve solo og i gruppe ved 75, 100, 140 og 200 % skalering samt genindlæsning og gendannelse ved deaktivering.
  - [x] Brugeren har bekræftet i spillet, at rettelsen virker. Klient, gruppestatus og skalering er ikke angivet særskilt.

- [x] **5. Mørkt udseende til buffs**
  - [x] `/sqol darkbuffs` eller **Interface → Dark buff borders** giver [buffikonerne](output/dark-ui/05-buffs.png) en mørk, afrundet kant. Valget er slået fra som standard. Kanten følger ikonet uden at flytte rækken eller ændre Blizzards tekster, værktøjstip og pil.
  - [x] `tests/darkui.lua` simulerer vandret og lodret layout ved 75, 100, 140 og 200 % skalering, sammenfoldning og udvidelse, genbrug af knapper, genindlæsning og deaktivering efter kamp.
  - [x] Brugeren har bekræftet i spillet, at de mørke kanter virker. De enkelte skaleringer, værktøjstip, pilen, `/reload` og deaktivering er ikke bekræftet særskilt for begge klienter.

- [x] **6. Venstrestil spillerens buffs**
  - [x] [Billedet](output/dark-ui/06-alignment.png) viser målrammen (`TargetFrame`). På det fulde skærmbillede fra WoW Forever har Soren valgt sig selv som mål.
  - [x] `DarkUnits.lua` venstrestiller rækkerne over den mørke målramme. Blizzard styrer stadig rækkeskift og ikoner. Placeringen under målet og spillerens separate buffrække fra punkt 5 er uændret.
  - [x] `tests/darkui.lua` simulerer tilføjelse og udløb, op til tre rækker ved 75, 100, 140 og 200 % skalering, Edit Mode, genindlæsning og deaktivering efter kamp. Testen kontrollerer også, at varighed, antal, værktøjstip og de mørke kanter fra punkt 5 bevares.
  - [x] Brugeren har bekræftet i spillet, at venstrestillingen virker. Klient og de enkelte testscenarier er ikke angivet særskilt.

- [x] **7. Gør Hunter-kæledyrets statusikon tydeligere**
  - [x] `/sqol darkpet` giver [humørikonet](output/dark-ui/07-pet.png) en mørk baggrund og afrundet kant inden for ikonets egne mål. Blizzard styrer stadig humør, synlighed, værktøjstip og placering. Der er ingen ny indstilling.
  - [x] `tests/darkui.lua` simulerer de tre humørtilstande, skift via `UNIT_HAPPINESS`, værktøjstip, tilkaldelse, skift, afsked, køretøjer, Edit Mode ved 75, 100, 140 og 200 %, genindlæsning, deaktivering efter kamp og manglende eller utilgængeligt ikon.
  - [x] Brugeren har afprøvet kæledyrsrammen på sin Hunter i spillet og godkendt resultatet. Klient og enkelte testscenarier er ikke angivet særskilt.

- [x] **8. Venstrestil gruppelederens krone**
  - [x] `/sqol darkunits` flytter [kronen](output/dark-ui/09-leader.png) fra [placeringen over navnefeltet](output/dark-ui/01-party.png) til venstre kant over spillerammen. Blizzards guideikon bruger samme placering. Blizzard styrer fortsat synligheden.
  - [x] `tests/darkui.lua` og `tests/smoke.lua` simulerer lederskift i kamp, guideikon, Edit Mode ved 75, 100, 140 og 200 %, genindlæsning, beskyttede værdier, gendannelse efter kamp og højrestilling af ilvl og hastighed.
  - [x] Brugeren har bekræftet i spillet, at kronens placering virker. Klient, lederskift, skalering, `/reload` og deaktivering er ikke bekræftet særskilt.

- [x] **9. Mørk overskrift på minimappet**
  - [x] `/sqol darkminimap` eller **Interface → Dark minimap header** giver [bjælken med områdenavn og ur](output/dark-ui/10-minimap.png) en mørk, afrundet baggrund. Valget er slået fra som standard og er uafhængigt af **Square minimap**. I Forever får lange områdenavne lidt mindre plads for at holde afstand til uret.
  - [x] Lua-testene simulerer begge klienters layout, zoneskift, lange navne, sen indlæsning af uret, knapper, værktøjstip, Edit Mode ved 75, 100, 140 og 200 %, genindlæsning og gendannelse efter kamp.
  - [x] Brugeren har bekræftet i spillet, at den mørke overskrift på minimappet virker. Klient og de enkelte testscenarier er ikke angivet særskilt.

- [x] **10. Ny oversigt over indstillinger i `/sqol config`**
  - [x] Brugeren har godkendt designet. [Det tidligere vindue](output/dark-ui/11-settings.png) er erstattet af en fast kategorimenu, en side med plads til linjeskift og rulning samt faste genveje nederst. De 15 Dark UI-valg er samlet på én side i Retail og WoW Forever.
  - [x] `OptionsPopup.lua` bruger fortsat `SQOL.OptionSections`, `SQOL.ForEachOption` og `SQOL.SetOption`. `SQOL_DB.PopupCategory` gemmer den valgte kategori uafhængigt af sprog. Classic skjuler utilgængelige valg og viser kun Adventure Recap i bunden.
  - [x] `tests/options.lua` simulerer 11 sprogvarianter, fem klientprofiler og 75, 100, 140 og 200 % UI-skala med anslåede tekstmål. `tests/smoke.lua` dækker bl.a. genåbning, kategoriskift, rulning, slash-kommandoer og den alternative valgknap.
  - [x] De 13 ændrede addon-filer er kopieret til Retail og WoW Forever. Alle 26 kopier matchede projektets filer ved SHA-256-kontrol.
  - [x] Retail — brugeren har bekræftet i spillet, at rettelsen af værktøjstippet på AutoTrack virker. `GameTooltip:SetText` får nu tallet 1 som alpha før flaget for linjeskift. `tests/options.lua` genskabte fejlen før rettelsen og kontrollerer værktøjstip på afkrydsningsfelter og rullemenuer.
  - [x] WoW Forever — brugeren har bekræftet i spillet, at det nye indstillingsvindue virker, og har godkendt udseendet.
  - [x] Brugeren har bekræftet, at den synkroniserede version fra `1f0ab1a` virker i Retail, WoW Forever, Classic Era, Anniversary og Mists of Pandaria Classic. De enkelte indstillinger, sprog og UI-skalaer er ikke bekræftet særskilt.
  - [x] Retail og WoW Forever — brugeren har afprøvet Characters Summary og Adventure Recap i spillet og godkendt funktionen og det fælles udseende. `tests/options.lua` simulerer, at **Back to settings** vender tilbage til samme kategori og rulleposition fra begge vinduer.

Ved kodeændringer skal det være muligt at slå det mørke udseende fra igen. Brug `SQOL.CanUseValue()` og `SQOL.CanUseTable()` fra `Core.lua` ved beskyttede værdier. Skeln mellem Lua-test og afprøvning i Retail eller WoW Forever, også efter `/reload`.

## Mørkt udseende — afprøvning i spillet afsluttet

Brugeren har bekræftet, at alle 20 resterende klientprøver nedenfor er gennemført. De ti nye opgaver ovenfor følges særskilt.

De mørke udseender under **Interface** og **Reputation & XP** er slået fra som standard. Brug Blizzards egne rammer uden andre addons, der erstatter dem.

- [x] Brugeren har bekræftet i spillet, at den mørke spilleramme viser Zzz ved hvile og de krydsede sværd i kamp.
- [x] Retail — brugeren har bekræftet i spillet, at den tredje bjælke sidder korrekt i den mørke spilleramme på både Shaman og Druid.
- [x] Kontrollér i spillet, at layoutet tilpasses efter formskift og `/reload`, og at Mage stadig kun har én ressourcebjælke. Afprøv også den ekstra bjælke i Forever, hvor den er tilgængelig.
- [x] WoW Forever — brugeren har bekræftet udseendet af unitframes, actionbars, quest tracker og damage meter med billeder den 18. december 2026.
- [x] WoW Forever — brugeren har den 18. december 2026 godkendt udseendet af XP- og reputation-bjælkerne med centreret tekst og farvede tal.
- [x] Brugeren har bekræftet i spillet, at XP- og reputation-bjælkerne forbliver mørke efter `/reload`. Klienten er ikke angivet.
- [x] Retail — kontrollér de oprindelige fem udseender.
- [x] Brugeren har bekræftet, at castbar, taskebar, mikromenu, targetfarver og løft af skadetal virker. Klienten er ikke angivet.
- [x] Brugeren har godkendt de dæmpede farver på spillerens og målets helbredsbjælker.
- [x] Brugeren har bekræftet i spillet, at Target of Target viser den rigtige farve i solo. Klassefarven i grupper følges i punkt 2 ovenfor.
- [x] Brugeren har bekræftet i spillet, at Focus og Focus Target viser de rigtige farver.
- [x] Brugeren har bekræftet i spillet, at party frames viser de rigtige klassefarver.
- [x] Brugeren har bekræftet i spillet, at raid frames viser de rigtige klassefarver.
- [x] Brugeren har bekræftet i spillet, at kæledyrets ramme ser ud som ønsket.
- [x] Brugeren har bekræftet i spillet, at bossrammer og boss-castbars ser ud som ønsket.
- [x] Brugeren har bekræftet i spillet, at arenarammer og arena-castbars ser ud som ønsket.
- [x] Forever og Retail — prøv `/sqol darkarena` i en arenakamp. Kontrollér klassefarver, forberedelse, stealth, fokus ved højreklik, PvP-indikatorer, genindlæsning og uafhængig deaktivering.
- [x] Forever og Retail — prøv `/sqol darkcast` på arenamodstandere med og uden mørke arenarammer. Kontrollér placering, tekst og skjold ved casts, der ikke kan afbrydes.
- [x] Forever og Retail — prøv `/sqol darkboss` i en kamp med flere bosser. Kontrollér navne, portrætter, farver, helbred, ressourcer, castbars, raidmarkører, klik, faseskift og `/reload`.
- [x] Forever og Retail — kontrollér med `/sqol darkcast`, at bossers castbars er mørke både ved siden af og under rammerne. Prøv med og uden `/sqol darkboss`, og kontrollér skjoldet ved casts, der ikke kan afbrydes.
- [x] Forever og Retail — prøv `/sqol darkpet` ved tilkaldelse, skift og afsked med kæledyret. Kontrollér opdatering af helbred, ressource og buffs samt klik, kamp, køretøjer og `/reload`.
- [x] Forever og Retail — prøv `/sqol darkraid` med samlede og opdelte raidgrupper. Kontrollér rolleikoner, healing, gruppeskift, `/reload` og deaktivering uafhængigt af party frames.
- [x] Forever og Retail — kontrollér klik, rolleikoner, buffs, indkommende healing, gruppeskift, `/reload` og deaktivering af `/sqol darkparty` i begge gruppelayouts.
- [x] Kontrollér i spillet, at Target of Target skifter farve, når målet vælger en NPC. Skiftet er dækket af Lua-testen.
- [x] Begge klienter — prøv castbar med Smite, kanalisering og afbrydelse. Kontrollér tasker, tæller og mikromenu i Edit Mode og efter deaktivering.
- [x] Begge klienter — sammenlign targets helbredsbjælke med en spillers klassefarve og venlige, neutrale og fjendtlige NPC'ers navneplader.
- [x] Begge klienter — prøv `/sqol damageheight` på normale og kritiske træffere, efter `/reload` og ved deaktivering.
- [x] Begge klienter — kontrollér opdatering af rested XP og skift mellem XP, reputation og andre bjælker.
- [x] WoW Forever — brugeren har bekræftet, at rettelsen af kampmarkeringen, målets ressourcebjælke og portrættet på målets mål virker.
- [x] Retail — prøv Dark unit frames i kamp. Kontrollér, at den røde ring, skadetal og navnebaggrund er væk, at ressourcebjælken kun vises nederst på mål med ressourcer, og at den lille ramme viser portrættet.
- [x] WoW Forever — afprøv klik, menuer, buffs og skift af target/focus i kamp.
- [x] Retail — afprøv også unitframes med begrænsede kampdata, køretøjer og skift af ressource.
- [x] Begge klienter — kontrollér actionbars med tomme pladser, genvejstaster, cooldowns og skift af side. Placering og størrelse skal følge Edit Mode.
- [x] Begge klienter — kontrollér questlisten ved sammenfoldning, nye mål og aflevering samt damage meter med flere spillere, rulning og flere vinduer.
- [x] Begge klienter — kontrollér hvert valg efter `/reload`, og slå det fra igen. Sammenlign med referencebillederne.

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
  - Brugeren har bekræftet begge rettelser. Alle otte Lua-testfiler bestod via WSL. De 12 fejlsituationer blev efterprøvet i simulering. Brugeren har efterfølgende bekræftet, at klientprøverne er gennemført.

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
