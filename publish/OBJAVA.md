# Objava igre

Stanje 26.12.2026: igra je objavljena (verzija 100, 12:04) i otvorena za igrače 16+. Naziv, opis, ikonica i šest slika su na stranici. Fale snimak i upitnik.

## Naziv

**Giant Robot Fight 🤖💥**

Druga dva predloga: `Robot Knockout 🤖💥`, `Mech Fight Arena 🤖`. Pretraga na internetu 26.12.2026. nije našla Roblox igru baš sa ovim nazivom (najbliže su „Mecha Mayhem“, „Ragdoll Robot Boxing“ i „Create a Robot Fighter“). Pre objave ga ipak ukucaj i u pretragu na samom Robloxu.

## Opis (kopiraj ceo blok; Roblox prima najviše 1000 znakova)

```
Jump into a giant robot and knock your enemy out! 🤖💥
Your arm opens plate by plate and turns into a cannon.

🤖 FOUR ROBOTS
❄️ Frost Breaker – freezes everything around it
🔥 Magma Breaker – breathes fire
⚡ Volt Reaper – strikes like lightning
🛡️ Iron Colossus – a walking fortress

🎮 FOUR GAMES, alone or with friends
⚔️ Duel  🤝 2 vs 2  🌊 Waves  🥇 Cup

🗺️ FOUR MAPS: City, Ice, Lava, Orbit

👊 Challenge any player on the server, or meet friends in a lobby
🧠 Or fight only the computer, from Easy to Extreme
🧱 Hide behind covers, until they break
🎨 Win fights, get points, unlock new colors
🏆 Climb the leaderboard

Colors only change how your robot looks. Every fight is fair.

CONTROLS
WASD – walk
Left click – punch or shoot
Right click – shield
Space – boost to any side
C – cannon
R – power
V – cockpit view
H – hide or show the controls
G – choose a robot and who to fight
```

## Slike i snimak

| Fajl | Gde ide |
|---|---|
| `publish/icon.png` (512 x 512) | Icon |
| `publish/thumbnail-1-inferno.jpg` do `thumbnail-6-cannon.jpg` (1920 x 1080) | Thumbnails, ovim redom. Uključi ih 2 do 5 i za početnu stranu (Home Page): Roblox onda svakom igraču sam bira najbolju |
| `captures/promo-video.mp4` (1920 x 1080, 29,6 s, 26 MB) | Video. Besplatno je, ali su dozvoljena samo 3 slanja mesečno, i odbijeni se broje. Roblox ga prvo pregleda. Muzika je "Fear the Machines (a 30)" iz Roblox prodavnice zvukova (broj 1837761069, APMOfficial), a Roblox dozvoljava muziku iz svog kataloga u snimku za stranu igre, bez reči. Za YouTube ili TikTok to nije potvrđeno: tamo stavi drugu muziku |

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
| Najviše igrača (Max Players) | **8** (podešeno 26.12.2026) | Svaki par ima svoju borbu, a svaka šalje oko 5 KB/s svim igračima na serveru. Kup prima najviše 8 |
| Uređaji | računar, telefon, tablet | Tu su napravljene komande. Konzolu i VR ostavi isključene: džojstik u borbi nije isproban |
| Žanr (Genre) | Action, Battlegrounds & Fighting (već stoji) | Roblox ne da promenu do 24.1.2027 |
| Privatni serveri | besplatni | Lakše se igra sa drugarima |
| Allow Mesh / Image APIs | **uključeno** | Bez toga nema nijednog robota. Posle objave prvo to pogledaj |
| API Services (Security) | uključeno | Samo za probe u Studiju |
| HTTP Requests | isključeno | Ne treba nam |

## Pre objave

1. [x] U Studiju: Experience Settings > Security > **Enable Studio Access to API Services** (uključeno 25.12.2026).
2. [x] Provera pravog čuvanja: prošla, i tabela najboljih se upisuje (25.12.2026). Baza odgovara i 26.12.2026.
3. [x] Ostaci Snow Dig igre (`ServerScriptService.Server`, `StarterPlayerScripts.Client`, `ServerStorage.UnitTest`) su obrisani iz mesta 26.12.2026.
4. [ ] Podešavanja iz tabele iznad.
5. [x] Ctrl+S u Studiju, pa File > Publish to Roblox (verzija 100). Tako i posle svake izmene.
6. [x] Creator Hub: naziv, opis, ikonica i šest slika (26.12.2026). Slike za početnu stranu (Home Page) nisu posebno poslate: Roblox tamo pokazuje prvu.
   - [ ] Snimak: šalje ga vlasnik (Videos), jer ima više od 10 MB.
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
