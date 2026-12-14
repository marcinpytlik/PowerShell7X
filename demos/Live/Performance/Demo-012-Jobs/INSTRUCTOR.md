# Demo 012 — Background Jobs i izolacja procesu

Czas: 6 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik rozumie cykl Start-Job, Wait-Job, Receive-Job, Remove-Job oraz granicę procesu.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. Wymagany działający Start-Job i możliwość uruchomienia procesu potomnego PowerShell. Wyświetl PID bieżącej sesji przed demo. Nie przekazuj poświadczeń ani obiektów połączeń.

## Harmonogram

- 0–1 min — pokaż $PID i zapytaj, czy job wykona się w tym samym procesie.
- 1–2 min — omów Start-Job i obiekt zadania.
- 2–3 min — wyjaśnij różnicę między Wait-Job i Receive-Job.
- 3–4 min — uruchom Demo.ps1 i porównaj PID z nadrzędnym.
- 4–5 min — omów serializację, stan joba i usuwanie w finally.
- 5–6 min — pokaż kontrolę pozostałych zadań i zastosowania.

## Polecenia na żywo

```powershell
$PID
$before = @(Get-Job | Select-Object -ExpandProperty InstanceId)
$r = ./Demo.ps1
$r | Format-List *
$r.PID -ne $PID
@(Get-Job | Where-Object { $_.InstanceId -notin $before }).Count
```

Polecenia poza właściwym wywołaniem Demo.ps1 stanowią rozszerzenie instruktorskie.

## Omówienie kodu

Start-Job tworzy lokalne zadanie działające w odrębnym procesie. Wait-Job oczekuje na stan końcowy, ale sam nie odbiera danych i nie jest dowodem sukcesu. Receive-Job odbiera dane i błędy; wynik przechodzi granicę serializacji. Skrypt tworzy PSCustomObject z PID oraz Result=42. Metadane transportu, np. PSComputerName lub RunspaceId, mogą być obecne. finally usuwa konkretny job, także gdy odbiór zgłosi wyjątek. Wait-Job nie ma w tej wersji limitu czasu, a skrypt nie wymusza sprawdzenia State=Completed.

## Pytania i odpowiedzi

**Czy Wait-Job zwraca wynik obliczenia?** Nie, służy oczekiwaniu na job.

**Czy odebrany obiekt jest żywym obiektem procesu potomnego?** Zwykle nie, jest wynikiem serializacji i deserializacji.

**Czy Remove-Job usuwa wszystkie zadania?** Tutaj nie, wskazujemy tylko utworzony job.

## Pułapki i plan awaryjny

Jeżeli Start-Job nie działa, sprawdź wersję PowerShell i możliwość tworzenia procesów. Nie uruchamiaj Remove-Job *; zachowaj cudze joby. W razie zawieszenia przerwij własną demonstrację i sprawdź jej zasoby. Nie twierdź, że skrypt ma wbudowany timeout. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Izolowane uruchamianie zadań administracyjnych i zbieranie wyników. Produkcyjnie dodaj timeout, kontrolę stanów, politykę błędów i jawny kontrakt danych.
