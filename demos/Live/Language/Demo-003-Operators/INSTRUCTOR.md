# Demo 003 — Operatory nowoczesnego PowerShell

Czas: 5 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Null, pusty tekst i niepowodzenie polecenia to różne stany.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji, lokalna sesja laboratoryjna. Sprawdź wcześniej `pwsh -NoProfile -File ./Demo.ps1`. Nie zmieniaj konfiguracji produkcyjnej.

## Harmonogram

- 0–1 min: zapytaj, czy pusty tekst jest null.
- 1–2 min: wyjaśnij ?? i ??=.
- 2–3 min: uruchom Demo.ps1, pokaż ?. oraz operator trójargumentowy.
- 3–4 min: omów && i pusty tekst na końcu.
- 4–5 min: zadaj pytania i podsumuj.

## Polecenia na żywo

```powershell
./Demo.ps1
$null ?? 'default'; '' ?? 'not used'; $true ? 'yes' : 'no'
```

## Omówienie kodu

?? wybiera prawą stronę wyłącznie dla null, ??= przypisuje tylko przy null. Po przypisaniu assigned długość wynosi 8; zapis ${value}?.Length rozdziela nazwę zmiennej od operatora. && wykonuje prawą stronę po powodzeniu lewej.

## Pytania i odpowiedzi

Czy 0 albo pusty tekst uruchamia ?? fallback? Nie. Czy && oznacza równoległość? Nie, zależy od powodzenia lewej strony.

## Pułapki i plan awaryjny

Na starszym hoście składnia może nie działać; sprawdź pwsh i wersję. Pusty ostatni wiersz nie oznacza braku wykonania. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Domyślne wartości konfiguracji i warunkowe łączenie poleceń.
