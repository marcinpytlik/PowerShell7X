# Demo 002 — Pipeline obiektowy

Czas: 6 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Administrator często potrzebuje właściwości procesu, a nie tekstu wyświetlonego w tabeli.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji, lokalna sesja laboratoryjna. Sprawdź wcześniej `pwsh -NoProfile -File ./Demo.ps1`. Nie zmieniaj konfiguracji produkcyjnej.

## Harmonogram

- 0–1 min: zapytaj, czy wynik Get-Process jest tekstem.
- 1–2 min: wyjaśnij właściwości i metody.
- 2–4 min: uruchom Demo.ps1, pokaż Get-Member, projekcję i typ.
- 4–5 min: porównaj Select-Object z Format-Table.
- 5–6 min: omów ponowne użycie danych.

## Polecenia na żywo

```powershell
./Demo.ps1
Get-Process -Id $PID | Get-Member; Get-Process -Id $PID | Select-Object Name,Id,WorkingSet64
```

## Omówienie kodu

Get-Process -Id $PID wybiera bieżący proces. Get-Member opisuje typ oraz członków. Select-Object tworzy projekcję, a GetType pokazuje rzeczywisty typ oryginalnego obiektu. Format-Table powinno występować na końcu prezentacji.

## Pytania i odpowiedzi

Czy Select-Object zmienia proces? Nie. Czy WorkingSet64 jest pamięcią prywatną? Nie, to working set w bajtach.

## Pułapki i plan awaryjny

Jeżeli konsola miesza formatowanie, wykonaj osobno polecenia z sekcji live. Nie kończ pipeline Format-Table przed dalszym filtrowaniem. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Inwentaryzacja procesów i eksport danych do CSV lub JSON.
