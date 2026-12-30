# ShroomCollector

Roblox hra o sbírání hub. Kód je v tomhle repu, mapa a modely jsou v souboru místa.

## Jak se hraje

Sbírej houby na poli, prodej je u stánku, kup vylepšení a dostaň se ke vzácnějším druhům.

- **Red, Iced:** stačí se dotknout nebo kliknout. **Sun:** jen kliknout.
- **Click shroom:** boss s HP. Houbu získá hráč s největším poškozením, ostatní mince podle podílu.
- **Rainbow shroom:** stůj v kruhu 60 s. S více hráči to jde rychleji a houbu dostanou všichni.

## Zóny a levely

Osm zón se odemyká levelem: 1, 3, 6, 10, 15, 20, 26 a 33. Kolem zamčené zóny je bariéra, kterou má každý hráč podle
svého levelu (`src/client/Ui/Barriers.luau`), a server navíc vrací každého, kdo by se dovnitř dostal jinak
(`src/server/Services/ZoneGuard.luau`). Do odemčených zón se dá cestovat přes tlačítko Map.

Nový druh houby je jeden řádek `species(...)` na konci `MushroomData.luau` a jeden záznam v zóně ve `WorldMap.luau`.

## Kde co upravit

| Co | Soubor |
| --- | --- |
| Hodnoty, HP, XP a požadovaný level hub | `src/shared/Modules/MushroomData.luau` |
| Zóny, jejich houby, levely, tvar krajiny | `src/shared/Modules/WorldMap.luau` |
| Jak daleko, hustě a rychle houby rostou | `src/server/Services/MushroomSpawner.luau` |
| Barvy terénu, stromy a kulisy | `src/tools/WorldBuilder.luau` |
| Ceny a maxima vylepšení | `src/shared/Modules/Upgrades.luau` |
| Křivka levelů, batoh, násobiče | `src/shared/Modules/Progression.luau` |
| Ukládání | `src/server/Services/PlayerData.luau` |

## Svět

Terén se staví jednou v editoru a ukládá se s místem. Ve Studiu (ne při hraní) vlož do Command Baru:

```lua
require(game.ServerStorage.WorldBuilder:Clone()).Build()
```

Potom místo ulož. Terén můžeš dál ručně upravovat v Terrain Editoru, další spuštění ale ruční úpravy přepíše.
Původní rovná mapa zůstane v `ServerStorage/OldMap`.

Houby rostou jen kolem hráčů uvnitř zón a hledají si povrch samy, takže terén může mít libovolný tvar.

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
