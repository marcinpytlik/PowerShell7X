# Demo 006 — Advanced functions i kontrakt parametrów

Czas: 7 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik odróżnia wiązanie i walidację parametrów od logiki funkcji oraz potrafi wykorzystać jej wynik jako obiekt.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. Nie używamy danych produkcyjnych. Funkcja jest zdefiniowana wewnątrz Demo.ps1; po zwykłym wywołaniu skryptu nie zakładaj jej dostępności w sesji nadrzędnej.

## Harmonogram

- 0–1 min — zapytaj, co powinien zrobić kalkulator po otrzymaniu zera.
- 1–2 min — pokaż CmdletBinding, Mandatory, typ int i ValidateRange.
- 2–3 min — omów domyślne Days=30 i wynik PSCustomObject.
- 3–5 min — uruchom skrypt, pokaż wynik 750 oraz kontrolowany błąd DailyGB=0.
- 5–6 min — pokaż projekcję wyniku i krótką próbę wartości granicznych w izolowanym zakresie.
- 6–7 min — omów różnicę między błędem kontraktu i błędem wykonania.

## Polecenia na żywo

```powershell
./Demo.ps1
& {
    . ./Demo.ps1 | Out-Host
    Get-StorageEstimate -DailyGB 1 -Days 1
    Get-StorageEstimate -DailyGB 10000 -Days 365
    try { Get-StorageEstimate -DailyGB 25 -Days 366 } catch { $_.Exception.Message }
}
```

Pierwsze wywołanie jest właściwą demonstracją. Dalsze polecenia są opcjonalnym rozszerzeniem instruktorskim.

## Omówienie kodu

CmdletBinding udostępnia common parameters. DailyGB jest obowiązkowy, całkowity i mieści się w 1–10000; Days jest opcjonalny, 1–365, domyślnie 30. Walidacja działa przed wejściem do ciała funkcji. PSCustomObject zachowuje trzy właściwości, nie wymusza formatowania. Wartość 0 jest odrzucana i przechwytywana przez try/catch skryptu. Jednostki nazywamy GB zgodnie z kontraktem tej funkcji; nie wykonuje ona konwersji GB/GiB.

## Pytania i odpowiedzi

**Czy Mandatory oznacza walidację zakresu?** Nie, to osobne atrybuty.

**Czy zwracany komunikat błędu jest wynikiem kalkulacji?** Nie; pochodzi z catch i trafia tutaj do success stream jako tekst.

**Czy [int] odrzuca każde wejście ułamkowe?** Nie należy tak zakładać: PowerShell może dokonać konwersji typu przed walidacją.

## Pułapki i plan awaryjny

Jeżeli pojawi się monit o parametr, przerwij go i podaj DailyGB jawnie. Nie zmieniaj zakresów, żeby wymusić PASS. Dodatkowe próby wykonuj w bloku &, nie pozostawiaj funkcji w globalnym zakresie. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Walidacja parametrów skryptu pojemności dysków, retencji lub backupów. Przed produkcyjnym zastosowaniem ustal jednostki, zakresy oraz jednolity kontrakt strumienia wyjściowego.
