# LD-03G.3B — Professional Demo Runner

Runner korzysta z catalog.json oraz Test-DemoEnvironment.ps1. Nie zmienia skryptów demonstracyjnych. Uruchamiaj wyłącznie w zatwierdzonym środowisku szkoleniowym.

## Tryby

```powershell
./demos/Live/Invoke-Demo.ps1 -List
./demos/Live/Invoke-Demo.ps1 -List -Group Performance
./demos/Live/Invoke-Demo.ps1 -Preflight
./demos/Live/Invoke-Demo.ps1 -Id 024 -ShowInstructor
./demos/Live/Invoke-Demo.ps1 -Id 024 -ShowExpectedOutput
./demos/Live/Invoke-Demo.ps1 -Id 015
./demos/Live/Invoke-Demo.ps1 -Group Language
```

Tryby są rozłączne. List może filtrować po Id i Group; brak dopasowania jest błędem. Dokumentacja wymaga pojedynczego Id. Bez PassThru prezentacja jest konsolowa. PassThru zwraca rekordy katalogu, obiekt preflight, tekst Markdown albo raport wykonania zależnie od trybu.

## Wykonanie

Przed wykonaniem runner wywołuje preflight raz. Standardowe demo z READY jest uruchamiane sekwencyjnie w osobnym pwsh z NoProfile, bez przekazywania dodatkowych argumentów; bieżący katalog nie jest zmieniany. Wyjście demonstracji trafia do hosta, nie do obiektu raportu. Pomiar DurationMs obejmuje wywołanie procesu i prezentację wyniku. Nie przechowujemy logu stdout/stderr. Wszystkie rekordy zawierają Id, Name, Group, Status, ExitCode, DurationMs i Reason.

| Status | Znaczenie |
|---|---|
| PASS | Proces potomny zakończył się kodem 0 lub SQL/podpisywanie zwróciło raport zgodny z kontrolowanym kontraktem, lub interaktywny podgląd zakończył się bez wyjątku; nie jest to pełny audyt |
| FAIL | Niezerowy kod wyjścia lub błąd wywołania |
| SKIP | Brak gotowości, blokada SQL lub niewykonanie po wcześniejszym FAIL |

Domyślnie po pierwszym FAIL reszta grupy otrzymuje SKIP. ContinueOnError pozwala kontynuować; nie omija preflight. ExitCode i DurationMs są null dla SKIP. Raport Summary zawiera Total, Passed, Failed, Skipped.

```powershell
$r = ./demos/Live/Invoke-Demo.ps1 -Group Language -PassThru
$r.Results
$r.Summary
if ($r.Summary.Failed -gt 0 -or $r.Summary.Skipped -gt 0) {
    throw 'Training execution incomplete'
}
```

Tryb PassThru zwraca raport także przy FAIL/SKIP; odpowiedzialność za kod zakończenia automatyzacji spoczywa na wywołującym. Bez PassThru runner zgłasza wyjątek po prezentacji raportu przy FAIL oraz przy SKIP pojedynczego Id. Grupa z samymi PASS/SKIP nie zgłasza wyjątku. Brak gotowości środowiska lub błędy infrastruktury runnera mogą przerwać wykonanie przed raportem.

## Bezpieczeństwo i ograniczenia

Demo 030 bez jawnego trybu RunSql oraz w grupie jest SKIP, niezależnie od zmiennej środowiskowej. Podpisywanie i podgląd HTML wymagają jawnych trybów pojedynczego Id; grupy ich nie aktywują. Szczegóły: [OPTIONAL-MODES.md](OPTIONAL-MODES.md). Szczegóły SQL: [SQL-GUARDS.md](SQL-GUARDS.md). Rekordy zawierają dodatkowo ExecutionMode (None/ChildProcess/InProcess), SqlHealth, ErrorType, Signing i PreviewRequested. Dla SQL, jawnego podpisywania oraz podglądu ExitCode pozostaje null; nie powstaje proces potomny.

Walidacja katalogu wymaga dokładnych 30 identyfikatorów i zgodności względnej ścieżki z grupą, nazwą i Id. Sprawdzenie leksykalne ścieżek nie chroni przed zmodyfikowanym repozytorium lub dowiązaniami/reparse points; uruchamiaj z zaufanego checkout. Nie ma timeoutu procesu potomnego ani automatycznego anulowania, nie jest to sandbox. Preflight jest migawką, nie gwarancją sprawności. Nie instalujemy modułów, nie zmieniamy konfiguracji, nie wykonujemy automatycznej naprawy. Testy wykonawcze runnera wymagają lokalnej akceptacji.
