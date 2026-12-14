# Demo 025 — Configuration Drift — baseline i odchylenia

Czas: 7 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik porównuje oczekiwane i aktualne wartości konfiguracji, odróżnia detekcję od automatycznej naprawy i rozumie ograniczenia porównania kluczy.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. Wyłącznie dwie fikcyjne ordered hashtable w pamięci. Skrypt nie łączy się z SQL Server, nie czyta rejestru i nie zmienia konfiguracji.

## Harmonogram

- 0–1 min — zapytaj, skąd wiadomo, że konfiguracja nadal odpowiada zatwierdzonemu stanowi.
- 1–2 min — pokaż baseline i current oraz typy wartości.
- 2–3 min — omów iterację baseline.Keys i operator -ne.
- 3–5 min — uruchom demo, odfiltruj Drift=True.
- 5–6 min — omów brakujące i dodatkowe klucze oraz normalizację typów.
- 6–7 min — omów zatwierdzanie baseline i reakcję na odchylenia.

## Polecenia na żywo

```powershell
$r = @(./Demo.ps1)
$r | Format-Table -AutoSize
$r | Where-Object Drift
# Przykład kontroli oczekiwanych odchyleń:
$changed = @($r | Where-Object Drift | Select-Object -ExpandProperty Setting)
$changed -join ', '
```

Polecenia uzupełniające służą interpretacji i dodatkowej kontroli instruktorskiej.

## Omówienie kodu

Baseline zawiera Port=1433, Encryption=True, MaxConnections=100; current odpowiednio 1433, False, 150. Iterujemy tylko po kluczach baseline i porównujemy wartości operatorem -ne, który ma semantykę porównania PowerShell (w tym możliwe konwersje typów). Raport zwraca Setting, Expected, Actual, Drift. Nie wykrywa jawnie kluczy istniejących wyłącznie w current, nie klasyfikuje osobno brakujących kluczy i nie implementuje porównania zagnieżdżonych struktur. Encryption i MaxConnections to fikcyjne parametry, nie odczyt rzeczywistych opcji SQL Server. Drift=True oznacza różnicę, nie dowód incydentu bezpieczeństwa. Skrypt nie naprawia żadnej wartości.

## Pytania i odpowiedzi

**Czy Drift=True oznacza nieautoryzowaną zmianę?** Nie, może być zatwierdzoną zmianą wymagającą aktualizacji baseline.

**Czy wykryjemy każdy dodatkowy klucz?** Nie; iteracja obejmuje wyłącznie baseline.Keys.

**Czy wartości o różnych typach zawsze zostaną odróżnione?** Nie; potrzebna jest jawna normalizacja lub kontrola typu.

**Czy wykrycie odchylenia powinno automatycznie przywrócić konfigurację?** Nie bez polityki, zgody i oceny wpływu.

## Pułapki i plan awaryjny

Jeżeli wynik różni się od kontraktu, sprawdź wartości i typy fikstur. Nie próbuj naprawiać ustawień rzeczywistej instancji SQL. Przed produkcyjną adaptacją dodaj obsługę brakujących/nadmiarowych kluczy i kontrolę wersji baseline. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Porównanie zatwierdzonych ustawień instancji, usług i konfiguracji wdrożeniowej z odczytem kontrolnym. Produkcyjnie chroń baseline, raportuj nieznany stan oddzielnie od driftu i wymagaj autoryzacji przed remediation.
