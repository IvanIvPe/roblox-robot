# Objava igre

Sve je spremno na računaru, ništa nije poslato na Roblox. Redosled ispod je redosled klikova.

## Naziv

**Giant Robot Fight 🤖💥**

Druga dva predloga: `Robot Knockout 🤖💥`, `Mech Fight Arena 🤖`. Pretraga na internetu 26.12.2026. nije našla Roblox igru baš sa ovim nazivom (najbliže su „Mecha Mayhem“, „Ragdoll Robot Boxing“ i „Create a Robot Fighter“). Pre objave ga ipak ukucaj i u pretragu na samom Robloxu.

## Opis (kopiraj ceo blok)

```
Jump into a giant robot and knock your enemy out! 🤖💥

Your arm opens plate by plate and turns into a cannon. Shoot from far away, or run in and hit with a drill, a claw, two blades or a huge hammer.

🤖 FOUR ROBOTS
❄️ Frost Breaker – freezes everything around it
🔥 Magma Breaker – breathes fire out of its chest
⚡ Volt Reaper – shoots forward like lightning and cuts
🛡️ Iron Colossus – a walking fortress with a quake hammer

🎮 FOUR GAMES, alone or with friends
⚔️ Duel – one against one
🤝 2 vs 2 – you and a friend against two robots
🌊 Waves – how long can you hold out?
🥇 Cup – eight robots, one winner

🗺️ FOUR MAPS, or a random one every time
🌃 City – neon lights at night
🧊 Ice – covers break fast and grow back fast
🌋 Lava – thick rocks under a volcano
🪐 Orbit – open space, little to hide behind

👊 Challenge any player on the server, or meet your friends in a lobby
🧠 Or fight only the computer: Easy, Normal, Hard and Extreme. Nobody interrupts you
👀 Watch the fights of others
🧱 Hide behind covers, until they break
🎨 Win fights, get points, unlock new colors
🏆 Climb the leaderboard

Colors only change how your robot looks. Every fight is fair.

CONTROLS
WASD – walk
Left click – punch or shoot
Right click – shield
Space – boost to any side
C – open and close the cannon
R – power
V – cockpit view
G – choose a robot and who to fight
```

## Slike i snimak

| Fajl | Gde ide |
|---|---|
| `publish/icon.png` (512 x 512) | Icon |
| `publish/thumbnail-1-inferno.jpg` do `thumbnail-6-cannon.jpg` (1920 x 1080) | Thumbnails, ovim redom. Uključi ih 2 do 5 i za početnu stranu (Home Page): Roblox onda svakom igraču sam bira najbolju |
| `captures/promo-video.mp4` (1920 x 1080, 25 s) | Video. Besplatno je, ali su dozvoljena samo 3 slanja mesečno, i odbijeni se broje. Roblox ga prvo pregleda. Zvuk je iz igre i licenciran je samo za Roblox: za YouTube ili TikTok stavi drugi zvuk |

Sve je snimljeno u samoj igri, samo bez dugmadi na ekranu.

## Ko sme da igra: šta Roblox traži

Pravila sa create.roblox.com, pročitana 26.12.2026. Pre objave ih proveri još jednom, jer se menjaju.

| Za koga | Šta treba |
|---|---|
| Igrači 16+ i tvoji Trusted Friends | Nalog star bar 2 dana i u redu, provera godina (lice ili lična karta), prvo pitanje iz upitnika. Besplatno |
| Svi uzrasti, i deca | Sve gore, i još: uključena provera u dva koraka (2FA), lična karta ako imaš 18+, ceo upitnik sa ocenom Minimal, Mild ili Moderate, **i jedno od ovo dvoje**: Roblox Plus ili Premium pretplata aktivna bar 2 meseca, **ili** 1.000 Robuxa po igri (vraćaju se ako igra zadrži 25 vrlo aktivnih igrača) |

I kada sve to imaš, igra prvo ide samo igračima od 16 i više. Deci se otvara tek kad je odigra 100 vrlo aktivnih igrača u 60 dana.
Zato je redosled: prvo 16+ i prijatelji, bez plaćanja, pa odluka o ostalima kad vidimo kako ide. Plaćanje i lične podatke uneseš samo ti.

## Podešavanja

| Podešavanje | Vrednost | Zašto |
|---|---|---|
| Najviše igrača (Max Players) | **8** (sada je 60) | Svaki par ima svoju borbu, a svaka šalje oko 5 KB/s svim igračima na serveru. Kup prima najviše 8 |
| Uređaji | računar, telefon, tablet | Tu su napravljene komande. Konzolu i VR ostavi isključene: džojstik u borbi nije isproban |
| Žanr (Genre) | Fighting ili najbliže tome | Zavisi od toga šta lista nudi |
| Privatni serveri | besplatni | Lakše se igra sa drugarima |
| Allow Mesh / Image APIs | **uključeno** | Bez toga nema nijednog robota. Posle objave prvo to pogledaj |
| API Services (Security) | uključeno | Samo za probe u Studiju |
| HTTP Requests | isključeno | Ne treba nam |

## Pre objave

1. [x] U Studiju: Experience Settings > Security > **Enable Studio Access to API Services** (uključeno 25.12.2026).
2. [x] Provera pravog čuvanja: prošla, i tabela najboljih se upisuje (25.12.2026). Baza odgovara i 26.12.2026.
3. [ ] Obriši ostatke Snow Dig igre iz ovog mesta. Oni bi radili i u objavljenoj igri:
   - `ServerScriptService.Server` (skripta i 37 delova: kopanje, jaja, selo, prodavnica, božićni događaj)
   - `StarterPlayer.StarterPlayerScripts.Client` (skripta i 39 delova: ekrani i ljubimci iz Snow Dig-a)
   - `ServerStorage.UnitTest` (43 dela: provere iz Snow Dig-a)

   Ostaju: `MechServer`, `MechClient`, `Shared`, `Baseplate`, `SpawnLocation` i sve u Lighting. Igra bez ta tri ostatka radi, probano u posebnom mestu.
4. [ ] Podešavanja iz tabele iznad.
5. [ ] Ctrl+S u Studiju, pa File > Publish to Roblox.
6. [ ] Creator Hub: naziv, opis, ikonica, slike, snimak.
7. [ ] Upitnik o sadržaju (ispod).
8. [ ] Prvo pusti samo prijateljima. Odigrajte nekoliko borbi, pogledajte da li se poeni čuvaju i da li se roboti vide, pa tek onda otvori za sve.
9. [ ] Po želji: u Creator Hub-u prijavi `MechScore` kao Leaderboard, pa se poeni vide i u listi igrača.

## Upitnik o sadržaju: šta je tačno za našu igru

Pitanja se menjaju, pa odgovaraj po ovim činjenicama. Očekujemo ocenu Mild, jer se borba stalno ponavlja; ocenu daje upitnik.

- Nasilje: da, borba izmišljenih robota, stalno, u crtanom stilu. Varnice, vatra, dim i eksplozije. Nema krvi, nema ljudi koji stradaju.
- Strašan sadržaj, psovke, alkohol, romantika, kockanje: nema.
- Kupovina za Robux: nema. Nasumične nagrade: nema.
- Tekst koji igrači pišu ili crtaju u igri: nema (osim običnog Roblox četa).

## Šta nije isprobano

- Objavljena igra, pun server, pravi telefon, džojstik, i igre 2 vs 2, Waves i Cup sa više pravih igrača.
- Zvukovi su birani po nazivu i merenju jačine. Treba da ih posluša čovek.
