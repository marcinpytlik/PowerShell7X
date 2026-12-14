# Demo 019 — Windows Event Log — próbka, grupowanie i interpretacja

Czas: 7 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik umie ograniczyć zapytanie czasowo i ilościowo, grupować po ProviderName oraz EventId i odróżniać próbkę od pełnego zbioru zdarzeń.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. Windows z dostępem do dziennika System. Bez Internetu. Przed zajęciami sprawdź dostęp i usuń z prezentacji informacje identyfikujące środowisko. Domyślne okno 24 godziny, maksymalnie 200 zdarzeń.

## Harmonogram

- 0–1 min — zapytaj, czy identyczny Event ID u dwóch providerów ma to samo znaczenie.
- 1–2 min — pokaż FilterHashtable i zamrożone Start/End.
- 2–3 min — omów MaxEvents oraz obsługę NoMatchingEventsFound.
- 3–5 min — uruchom demo i przejrzyj grupy oraz poziomy.
- 5–6 min — pokaż sumy grup i LimitReached w PassThru.
- 6–7 min — omów korelację z incydentem i granice próbki.

## Polecenia na żywo

```powershell
./Demo.ps1
$r = ./Demo.ps1 -Hours 24 -MaxEvents 200 -PassThru
$r | Select-Object Log,Start,End,MaxEvents,SampleCount,LimitReached
$r.Groups | Select-Object -First 10
$r.Levels
$groupTotal = ($r.Groups | Measure-Object Count -Sum).Sum
$levelTotal = ($r.Levels | Measure-Object Count -Sum).Sum
([int]$groupTotal -eq $r.SampleCount) -and ([int]$levelTotal -eq $r.SampleCount)
```

Polecenia uzupełniające służą interpretacji lub dodatkowej kontroli instruktorskiej.

## Omówienie kodu

Start i End są wyznaczone raz; Get-WinEvent otrzymuje filtr LogName=System, StartTime i EndTime oraz MaxEvents. Domyślnie odczytywana jest ograniczona próbka najnowszych pasujących zdarzeń. Catch traktuje wyłącznie NoMatchingEventsFound jako pusty wynik, a inne błędy propaguje. Grupy łączą ProviderName i Id, ponieważ sam numer nie identyfikuje jednoznacznie znaczenia zdarzenia. Levels agreguje po liczbowym Level; LevelName może być lokalizowany. Konsola pokazuje top 10 grup, lecz PassThru przechowuje wszystkie grupy próbki. LimitReached=True oznacza osiągnięcie limitu, nie dowodzi liczby pominiętych zdarzeń; może istnieć dokładnie tyle zdarzeń. PassThru nie wypisuje ostrzeżenia konsolowego, dlatego odbiorca musi sprawdzić flagę.

## Pytania i odpowiedzi

**Czy SampleCount=200 oznacza dokładnie 200 zdarzeń w 24 godzinach?** Nie, to liczba odczytana przy limicie 200.

**Czy pusty wynik dowodzi braku problemów?** Nie, dotyczy tylko danego dziennika, okna i dostępnych danych.

**Czy Event ID bez providera wystarcza do diagnozy?** Nie.

**Czy Warning oznacza root cause?** Nie, wymaga korelacji czasu i innych źródeł.

## Pułapki i plan awaryjny

Przy odmowie dostępu nie zamieniaj błędu na pusty raport. Dla krótszej próby wybierz -Hours 1 -MaxEvents 50; zaznacz zmianę. Przy braku zdarzeń pokaż poprawny pusty raport. Nie czyść logu i nie eksportuj wrażliwych treści. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Daily Health Check i analiza incydentów Windows/SQL: korelacja providerów, czasu, poziomu i logów aplikacji. Produkcyjnie zastosuj jawne granice czasu, odpowiednią retencję oraz kompletne pobranie/paginację, jeśli potrzebujesz pełnych liczności.
