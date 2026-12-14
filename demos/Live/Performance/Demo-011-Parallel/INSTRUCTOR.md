# Demo 011 — ForEach-Object -Parallel i ThrottleLimit

Czas: 7 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik rozróżnia współbieżność operacji oczekujących od przyspieszenia obliczeń CPU i umie interpretować ThrottleLimit oraz Speedup.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. Przygotuj około 40 sekund na sam benchmark, bez gwarancji czasu. Nie uruchamiaj go w trakcie innych pomiarów. Start-Sleep symuluje oczekiwanie I/O, nie wykonuje faktycznych żądań sieciowych.

## Harmonogram

- 0–1 min — zapytaj, ile trwa 20 niezależnych operacji oczekujących po sekundzie.
- 1–2 min — omów wykonanie sekwencyjne i runspace w -Parallel.
- 2–3 min — pokaż ThrottleLimit 2, 5, 10, 20 oraz sposób obliczenia Speedup.
- 3–5 min — uruchom skrypt i wspólnie przewiduj wyniki kolejnych limitów.
- 5–6 min — porównaj pomiary z idealnym modelem oczekiwania.
- 6–7 min — omów narzut i dobór limitu do zasobu docelowego.

## Polecenia na żywo

```powershell
./Demo.ps1
# Krótsza ilustracja współbieżności, poza benchmarkiem:
1..4 | ForEach-Object -Parallel {
    Start-Sleep -Milliseconds 300
    [pscustomobject]@{ Item = $_; ProcessId = $PID }
} -ThrottleLimit 2
```

Polecenia poza właściwym wywołaniem Demo.ps1 stanowią rozszerzenie instruktorskie.

## Omówienie kodu

Measure-Command mierzy czas ścienny całego pipeline. Sekwencja obejmuje 20 wywołań Start-Sleep po sekundzie; jej pomiar jest wykonywany raz, a następnie używany w czterech porównaniach. -Parallel uruchamia bloki w oddzielnych runspace, domyślnie wykorzystując pulę; ThrottleLimit ogranicza jednoczesne wykonywanie bloków, nie liczbę procesów ani liczbę logicznych CPU. Idealny model bez narzutu to około ceil(20/limit) sekund dla tej fikstury. Speedup = SequentialSec / ParallelSec. Kolejność wyników pracy równoległej nie jest gwarantowana. Skrypt nie zwraca wyników poszczególnych operacji ani nie sprawdza ich liczby osobną asercją. Każdy wariant jest mierzony raz, więc jest to demonstracja, a nie rygorystyczny benchmark statystyczny.

## Pytania i odpowiedzi

**Czy limit 20 oznacza 20 procesów?** Nie, to limit współbieżnych bloków wykonania.

**Czy przyspieszenie zawsze rośnie z limitem?** Nie; narzut, rywalizacja o zasoby i ograniczenia systemu docelowego mogą pogorszyć wynik.

**Czy Start-Sleep dowodzi wydajności zapytań SQL?** Nie; modeluje jedynie oczekiwanie. Przy realnych zapytaniach dochodzą blokady, pula połączeń, CPU i I/O.

**Czy do współdzielonego obiektu można pisać bez synchronizacji?** Nie należy tego zakładać. $using: przekazuje referencję w tym scenariuszu wątkowym; używaj odpowiednich kolekcji współbieżnych lub agregacji po zakończeniu.

## Pułapki i plan awaryjny

Jeżeli pomiar trwa dłużej, wykorzystaj krótką ilustrację z czterema elementami. Nie porównuj jej liczb z pełnym benchmarkiem. Nie zwiększaj limitów na serwerze produkcyjnym w celu uzyskania efektownego wyniku. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Równoległe odczyty statusu instancji, plików lub endpointów z kontrolowanym limitem i odrębnymi timeoutami. Nie współdziel obiektu połączenia SQL między runspace bez wyraźnego kontraktu bezpieczeństwa wątkowego.
