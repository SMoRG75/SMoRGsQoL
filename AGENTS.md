# SMoRGsQoL

- Brug README.md til funktioner og understøttede klienter, TODO.md til plan og åbne prøver, CHANGELOG.md til versionshistorik og RELEASING.md til udgivelse. Sammenhold ældre status med kildekode og Git.
- Skriv Lua og kodekommentarer på engelsk. Brug eksisterende lokalisering i Locales/ til synlige tekster. Kontrollér indlæsningsrækkefølgen i SMoRGsQoL.toc og kompatibilitet mellem klienter. Respektér .gitattributes og CRLF.
- Kør `.\tests\Test-Local.ps1` fra Windows. Det kører alle selvstændige Lua-tests i tests/ med lokal Lua eller WSL. I Linux kan hver test køres fra roden med fx `lua tests/smoke.lua`.
- Angiv særskilt, hvad der er simuleret, og hvad brugeren har prøvet i Retail, WoW Forever eller Classic. Bevar eksisterende SavedVariables og undgå urelaterede ændringer i Libs/.
- Tjek .pkgmeta før pakning. Åbn altid ZIP-filen og kontrollér mappe, TOC, version og udelukkede udviklingsfiler. Push af v-tags udløser publicering. Udgiv kun efter konkret aftale.
