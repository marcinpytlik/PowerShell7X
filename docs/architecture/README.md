# Architektura

Warstwy: dokumentacja → materiały szkoleniowe → środowisko → toolkit → testy. Materiały nie zależą od danych produkcyjnych. Toolkit nie zależy od treści kursu. Demonstracje wywołują jawnie funkcje toolkitu; testy jednostkowe nie potrzebują sieci.

| Katalog | Odpowiedzialność |
|---|---|
| docs | decyzje, audyt, zgodność, fazy, dowody |
| instructor | wyłącznie publiczne wskazówki organizacyjne; prywatne treści poza repo |
| student | moduły, ćwiczenia, laboratoria, ściągi |
| environment | odtwarzalne środowiska i cleanup |
| toolkit | kod wielokrotnego użytku |
| tests | Unit, Integration, Acceptance |
| scripts | narzędzia walidacyjne |
| .github/workflows | przyszła automatyzacja CI |

Windows PowerShell 5.1 i PowerShell 7 są oddzielnymi hostami; zgodność modułów wymaga testów, a nie mechanicznej zamiany poleceń.
