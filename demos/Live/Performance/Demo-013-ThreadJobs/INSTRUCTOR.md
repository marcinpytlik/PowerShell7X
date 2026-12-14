# Demo 013 — Start-Job vs Start-ThreadJob

Czas: 7 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik porównuje izolację procesu, typ zwracanych obiektów i narzut uruchamiania dwóch modeli wykonania.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. Sprawdź Get-Command Start-ThreadJob. Nie instaluj modułu podczas zajęć. Uruchom oba warianty w tej samej sesji; pomiary nie są wielokrotnie powtarzane wewnątrz skryptu.

## Harmonogram

- 0–1 min — przypomnij granicę procesu z Demo 012.
- 1–2 min — omów zadanie w osobnym procesie i zadanie w osobnym runspace/wątku.
- 2–3 min — pokaż Get-Process -Id $PID i odczyt PSTypeNames.
- 3–5 min — uruchom skrypt, porównaj ParentPID, WorkerPID, Type i Ms.
- 5–6 min — zinterpretuj narzut i ograniczenia pojedynczego pomiaru.
- 6–7 min — omów wybór modelu, współdzielony stan i cleanup.

## Polecenia na żywo

```powershell
Get-Command Start-ThreadJob
$r = @(./Demo.ps1)
$r | Format-Table -AutoSize
$r | Select-Object Command,@{n='SameProcess';e={$_.ParentPID -eq $_.WorkerPID}},Type,Ms
```

Polecenia poza właściwym wywołaniem Demo.ps1 stanowią rozszerzenie instruktorskie.

## Omówienie kodu

Operator & wywołuje kolejno Start-Job i Start-ThreadJob z tym samym ScriptBlock. Worker wykonuje Get-Process dla własnego PID. W Start-Job wynik Process przechodzi serializację; PSTypeNames[0] typowo zaczyna się od Deserialized. Start-ThreadJob działa w procesie hosta w odrębnym runspace/wątku i zwykle zwraca żywy obiekt Process. Żywy obiekt nie oznacza bezpiecznego współdzielenia dowolnego stanu. Stopwatch rozpoczyna pomiar przed utworzeniem joba; Ms obejmuje start, oczekiwanie i odbiór, a nie końcowy Remove-Job. Każdy wariant ma jedną próbę i stałą kolejność, zatem porównanie jest orientacyjne, nie statystyczne.

## Pytania i odpowiedzi

**Czy ThreadJob ma osobny PID?** Nie w tym lokalnym scenariuszu.

**Czy deserializowany Process zachowuje wszystkie metody?** Nie, zwykle zachowuje reprezentację właściwości, nie pełne zachowanie żywego obiektu.

**Czy niższy narzut ThreadJob zawsze uzasadnia wybór?** Nie; izolacja procesu, awarie natywne i współdzielony stan również mają znaczenie.

## Pułapki i plan awaryjny

Jeśli polecenie Start-ThreadJob nie jest dostępne, pokaż wynik Demo 012 i omów kontrast bez deklarowania zaliczenia Demo 013. Nie instaluj modułu automatycznie. Jeśli pomiary nie wykazują oczekiwanej różnicy, omów narzut i powtórz jako osobną próbę; nie zmieniaj danych. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Krótkie równoległe odczyty metryk kontra zadania wymagające mocniejszej izolacji procesu. W obu przypadkach kontroluj stan, timeout i zasoby.
