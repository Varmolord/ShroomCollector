# ShroomCollector

Roblox hra o sbírání hub. Kód je v tomhle repu, mapa a modely jsou v souboru místa.

## Struktura

| Složka | Kam patří ve Studiu |
| --- | --- |
| `src/shared` | `ReplicatedStorage` |
| `src/server` | `ServerScriptService` |
| `src/client` | `StarterPlayer/StarterPlayerScripts` |
| `src/character` | `StarterPlayer/StarterCharacterScripts` |
| `src/gui` | `StarterGui` |
| `src/world` | `Workspace/MushroomSpawns` |
| `place/ShroomCollector.rbxl` | výchozí verze celé hry včetně mapy a modelů |

## Práce na hře

1. Ve složce projektu spusť `aftman install` a `rojo plugin install`, potom restartuj Studio.
2. Stáhni změny: `git pull`
3. Spusť `rojo serve` ve složce projektu.
4. Otevři hru ve Studiu a v pluginu Rojo dej **Connect**.

Skripty upravuj v souborech, ne ve Studiu: Rojo by změny ze Studia přepsalo.
Mapu, modely a vzhled GUI upravuj ve Studiu; Rojo je nechává být.

`rojo build` vytvoří jen skripty bez mapy a modelů. Nepublikuj ho, publikuj vždy ze Studia.
