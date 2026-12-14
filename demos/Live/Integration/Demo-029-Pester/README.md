# Demo 029 — Pester

Czas: 7 min. LD-03E — oczekuje na lokalną akceptację.

```powershell
./Demo.ps1
$r = ./Demo.ps1 -PassThru
```

Tworzymy funkcję Get-StorageEstimate i plik testowy Pester 5 w unikalnym katalogu tymczasowym. Siedem testów obejmuje zwykły wynik, ułamki, zero, górną granicę dni oraz trzy przypadki odrzucenia. BeforeAll ładuje funkcję do zakresu testów. Omów Arrange/Act/Assert oraz różnicę pomiędzy testowaniem wyrażenia a funkcji z kontraktem parametrów.

Wymaga zainstalowanego Pester >= 5.0; nie instaluje modułów. Kryterium: 7/7 Passed, zero Failed, cleanup. Funkcja jest osobną fiksturą dydaktyczną, nie współdzielonym kodem Demo 006.
