# ShroomCollector

Roblox hra o sbírání hub. Kód je v tomhle repu, mapa a modely jsou v souboru místa.

## Jak se hraje

Sbírej houby na poli, prodej je u stánku, kup vylepšení a dostaň se ke vzácnějším druhům.

- **Red, Iced:** stačí se dotknout nebo kliknout. **Sun:** jen kliknout.
- **Click shroom:** boss s HP. Houbu získá hráč s největším poškozením, ostatní mince podle podílu.
- **Rainbow shroom:** stůj v kruhu 60 s. S více hráči to jde rychleji a houbu dostanou všichni.

## Kde co upravit

| Co | Soubor |
| --- | --- |
| Hodnoty, HP, XP a požadovaný level hub | `src/shared/Modules/MushroomData.luau` |
| Šance a rychlost růstu | `src/world/SpawnPoint01/SpawnConfig01.luau` |
| Ceny a maxima vylepšení | `src/shared/Modules/Upgrades.luau` |
| Křivka levelů, batoh, násobiče | `src/shared/Modules/Progression.luau` |
| Ukládání | `src/server/Services/PlayerData.luau` |

## Struktura

| Složka | Kam patří ve Studiu |
| --- | --- |
| `src/shared` | `ReplicatedStorage` |
| `src/server` | `ServerScriptService` |
| `src/client` | `StarterPlayer/StarterPlayerScripts` |
| `src/character` | `StarterPlayer/StarterCharacterScripts` |
| `src/gui` | `StarterGui` |
| `src/world` | `Workspace/MushroomSpawns` |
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
