# Forest Exploration

Roblox hra o sbírání hub. Kód je v tomhle repu, mapa a modely jsou v souboru místa.

## Jak se hraje

Sbírej houby na poli, prodej je u stánku, kup vylepšení a dostaň se ke vzácnějším druhům.

- **Red, Iced:** stačí se dotknout nebo kliknout. **Sun:** jen kliknout.
- **Click shroom:** boss s HP. Houbu získá hráč s největším poškozením, ostatní mince podle podílu.
- **Rainbow shroom:** stůj v kruhu 60 s. S více hráči to jde rychleji a houbu dostanou všichni.

## Zóny a levely

Deset krajů je deset oddělených světů, každý uzavřený horami. Chodí se mezi nimi tunely (`WorldMap.Portals`,
`src/server/Services/TunnelService.luau`), které hráče nepustí do kraje nad jeho level. Server navíc vrací každého, kdo by se
dovnitř dostal jinak (`src/server/Services/ZoneGuard.luau`). Mapa ukazuje jen kraj, ve kterém hráč je, a tunely ven.
Tvar krajů kreslí `assets/source/map/gen.py`, do hry ho vypeče `python3 assets/source/map/bake.py`.

Kraj může stát ve vlastním place stejné hry. Ve všech places běží stejný kód a souřadnice, liší se jen tím, co postavil stavitel:
`require(game.ServerStorage.WorldBuilder:Clone()).Build("Forest")`, `.Build("Frost")` a tak dál, `.Build("All")` postaví celý svět
do jednoho place a `.Build()` obnoví to, co v place stojí. Kraj si place pamatuje v atributu `Region` ve Workspace. Cílový place
se pozná podle jména (musí obsahovat jméno kraje, třeba "Frost Ridge"), viz `Places.luau`, přenos dělá `TravelService.luau`.

Nový druh houby je jeden řádek `species(...)` na konci `MushroomData.luau` a jeden záznam v zóně ve `WorldMap.luau`.

## Kde co upravit

| Co | Soubor |
| --- | --- |
| Hodnoty, HP, XP a požadovaný level hub | `src/shared/Modules/MushroomData.luau` |
| Zóny, jejich houby, levely, tvar krajiny | `src/shared/Modules/WorldMap.luau` |
| Jak daleko, hustě a rychle houby rostou | `src/server/Services/MushroomSpawner.luau` |
| Barvy terénu, hustota lesa a kulisy | `src/tools/WorldBuilder.luau` |
| Ceny a maxima vylepšení | `src/shared/Modules/Upgrades.luau` |
| Křivka levelů, batoh, násobiče | `src/shared/Modules/Progression.luau` |
| Ukládání | `src/server/Services/PlayerData.luau` |

## Svět

Svět staví skript z terénu a hranatých modelů v `assets/ShroomPack.glb`. Postaví se jednou v editoru a uloží se s místem.

1. Ve Studiu (ne při hraní) dej **File > Import**, vyber `assets/ShroomPack.glb` a nech výchozí nastavení.
2. Do Command Baru vlož a spusť:

   ```lua
   require(game.ServerStorage.WorldBuilder:Clone()).Build()
   ```

3. Počkej na `Done` a místo ulož.

Import stačí udělat jednou, modely se uloží do `ServerStorage/ShroomModels`. Znovu je potřeba jen po změně `ShroomPack.glb`.
Další spuštění stavby přepíše ruční úpravy terénu a kulis ve složce `Workspace/World`.
Původní rovná mapa zůstane v `ServerStorage/OldMap`.

Houby rostou jen kolem hráčů a hledají si povrch samy, takže terén může mít libovolný tvar.

Modely se generují z `assets/source` (`npm install && node build.mjs`), spolu s nimi i `src/tools/ModelManifest.luau`.

### Cedule a postavy

Rozcestníky ve vesnici (`ArrowSign`) a brány zón (`ZoneGate`) staví `WorldBuilder`, text na desky maluje sám podle `WorldMap`.
Pohyby obchodníka a Barkleyho jsou v `src/client/Ui/Npcs.luau`, klouby v `src/shared/Modules/NpcRigs.luau`. Animace běží jen u hráče, server je neposílá.

### Kdo co vykupuje

- **Mr. Porcini** (stánky) kupuje jen houby.
- **Shelby** (šnek s batohem, chodí po lesních cestách) kupuje ovoce, bobule a oříšky. Trasu má v `TraderRoute.luau`, chování v `TraderService.luau`, vzhled a animace v `Ui/Trader.luau`.
- **Barkley** nic nekupuje, zadává jen úkoly.

Kolik mincí, měšců a pytlů se při výplatě objeví, určuje tabulka `Payout.Tiers` v `src/shared/Modules/Payout.luau`.

U Shelbyho se dá i nakupovat, zboží je v `src/shared/Modules/TraderGoods.luau`. Prut má `Soon = true`, dokud nebude hotové rybaření.
Shelby si občas natřese batoh a může mu z něj něco vypadnout. Šance a časy jsou nahoře v `TraderService.luau`, věci v `Items.LostOrder`.

### UI

Všechno je v `src/client/Ui`, stavebnice (barvy, tlačítka, okna) v `Theme.luau`, pohyb v `Motion.luau`.
Ikony jsou 3D modely z `ReplicatedStorage.Icons`, které připraví `WorldBuilder`. Žádné obrázky se nenahrávají.
Jmenovky ve světě kreslí `Plates.luau`, nápovědy u klávesy E `Prompts.luau`.

### Zvuky

Všechny zvuky vyrábí `assets/source/sounds.py` do jediného souboru `assets/ShroomSounds.ogg`. Hra si z něj pouští výřezy podle `SoundBank.luau`.
Soubor je potřeba jednou nahrát na Roblox (create.roblox.com, Development Items, Audio) a jeho číslo zapsat v Command Baru:

```lua
game.SoundService:SetAttribute("Pack", 1234567890)
```

Když se zvuky vygenerují znovu, posunou se jejich pozice a soubor se musí nahrát znovu.

### Obchodníci

Kdo co kupuje a za kolik je v `Traders.luau`, co se z batohu prodá počítá `Sale.luau`. Pohyby obchodníků zón jsou v `Ui/ZoneTraders.luau`, práce Mr. Porciniho u pultu v `Ui/Porcini.luau`, modely v `assets/source/traders.js` a `stall.js`.
Batohy na zádech: `Backpacks.luau`, `BackpackService.luau` a `assets/source/packs.js`. Cestu po kliknutí na Travel hledá `Route.luau` a kreslí `Ui/Guide.luau`.

### Houby a bossové

Každý z 37 druhů má vlastní model v `assets/source/shrooms.js` (ve hře `ReplicatedStorage.Mushrooms`), hodnoty v `MushroomData.luau` a místo výskytu ve `WorldMap.luau`.
Co kolem které houby létá a jaký efekt dává hráči, je v `Auras.luau` (server `AuraService.luau`, vzhled `Ui/AuraFx.luau`).
Souboje s bossy: útoky, poškození a čas na úhyb jsou v `BossAttacks.luau`, rozhoduje o nich server v `BossFight.luau`, efekty kreslí `Ui/BossFx.luau` a pohyb `Ui/Shrooms.luau`.

## Nepřátelé a lesní plody

Vlastnosti veverky (HP, rychlost, poškození, dohled) jsou v `src/shared/Modules/EnemyData.luau`, chování v
`src/server/Services/EnemyService.luau` a vzhled a animace v `src/client/Ui/Creatures.luau`.
Borůvky a žaludy mají ceny v `src/shared/Modules/Items.luau`.

Ovocné stromy obsluhuje `src/server/Services/FruitTreeService.luau` (počet kliknutí, šance, doba dorůstání), podoba ovoce
je v `src/shared/Modules/FruitModels.luau`.

Stromy pro jednotlivé zóny se nastavují v tabulce `BIOMES` ve `src/tools/WorldBuilder.luau`.

Mushroom Kingdom má navíc lupiče: party chodí po cestách, občas si na hráče počkají a hlídají své tábory. Co a kolik kradou, je v `Bandits`,
chování v `BanditService`. Zloděj s lupem utíká, po dopadení hráč dostane všechno zpátky, jinak si to vyzvedne v táboře lupičů.

## Zvláštní místa a počasí

Prameny, oázy, vraky, maják, skákací zahrady, vesnička na kůlech, svatyně, hrad, mlýny, dračí hnízdo a nebeské schody mají polohu i popis ve `Wonders`.
Krajina se pod nimi srovná a nic na nich nevyroste. Staví je `src/tools/WonderBuilder.luau`, poklady, bludičky a zakopané věci obsluhuje `WonderService`,
skákání, vítr a slabou gravitaci počítá klient (`WonderFx`). Bouře, výbuch sopky a padající hvězdy jsou v `Weather`.

## Tábořiště

Klávesa N otevře stavění. Co jde postavit, kam, za kolik a co se dá přihodit do ohně, je v `Camps` (stejná pravidla používá náhled i server), vzhled v `CampModels`,
všechno ostatní dělá `CampService`. Oheň hoří 30 minut, kotlík vydrží jedno vaření, podložka se hráči vrátí. Hvězdný prášek (víc XP pro všechny u ohně)
je produkt za Robux: čísla `StarPowder1` a `StarPowder5` patří do `Gamepasses`.

## Úkoly

Barkley (pařez) má tábor východně od vesnice. Příběhové úkoly a jejich texty jsou v `src/shared/Modules/Quests.luau`,
rozhovor a odměny v `src/server/Services/QuestService.luau`.

## Struktura

| Složka | Kam patří ve Studiu |
| --- | --- |
| `src/shared` | `ReplicatedStorage` |
| `src/server` | `ServerScriptService` |
| `src/client` | `StarterPlayer/StarterPlayerScripts` |
| `src/character` | `StarterPlayer/StarterCharacterScripts` |
| `src/gui` | `StarterGui` |
| `src/tools` | `ServerStorage` |
| `place/ShroomCollector.rbxl` | původní verze celé hry včetně mapy a modelů (záloha) |

## Práce na hře

1. Ve složce projektu spusť `aftman install` a `rojo plugin install`, potom restartuj Studio.
2. Stáhni změny: `git pull`
3. Spusť `rojo serve` ve složce projektu.
4. Otevři hru ve Studiu a v pluginu Rojo dej **Connect**.

Skripty upravuj v souborech, ne ve Studiu: Rojo by změny ze Studia přepsalo.
Mapu, modely a vzhled GUI upravuj ve Studiu; Rojo je nechává být.

**Pozor:** složky `ReplicatedStorage/Modules`, `ReplicatedStorage/Remotes`, `ServerScriptService`, `StarterPlayerScripts`
a `StarterCharacterScripts` patří celé Roju. Co do nich přidáš jen ve Studiu, to při připojení smaže.

Po změně `default.project.json` restartuj `rojo serve`.

`rojo build` vytvoří jen skripty bez mapy a modelů. Nepublikuj ho, publikuj vždy ze Studia.

## Testy

`lune run tests/run` ověří ukládání, ekonomiku, spawn a sestavení UI bez Studia (potřebuje [Lune](https://github.com/lune-org/lune)).
