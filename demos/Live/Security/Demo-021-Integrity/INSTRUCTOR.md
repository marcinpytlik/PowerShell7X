# Demo 021 — File Integrity — SHA256 i porównanie baseline

Czas: 6 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik rozróżnia dodanie, usunięcie i modyfikację pliku oraz wie, dlaczego sam hash nie potwierdza autora zmiany.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. Lokalny katalog tymczasowy z prawem zapisu. Demo tworzy własne pliki a.txt, b.txt, c.txt; nie używa plików produkcyjnych.

## Harmonogram

- 0–1 min — zapytaj, czy niezmieniona nazwa pliku oznacza niezmienioną zawartość.
- 1–2 min — pokaż Get-FileHash i baseline Name/Hash.
- 2–4 min — uruchom demo; prześledź modyfikację a.txt, usunięcie b.txt i dodanie c.txt.
- 4–5 min — omów unię nazw i kolejność warunków klasyfikacji.
- 5–6 min — wyjaśnij ograniczenia zaufania do baseline i cleanup.

## Polecenia na żywo

```powershell
$r = @(./Demo.ps1)
$r | Format-Table -AutoSize
$r | Where-Object Status -eq 'Modified'
```

Polecenia uzupełniające służą interpretacji i dodatkowej kontroli instruktorskiej.

## Omówienie kodu

Get-LabHash odczytuje pliki z jednego katalogu bez rekursji; Get-FileHash domyślnie używa SHA256. Baseline i current są tablicami obiektów Name/Hash. Unia nazw pozwala wykryć pozycje występujące tylko w jednym zbiorze. Brak w baseline oznacza Added, brak w current Removed, różny hash Modified, a pozostały przypadek Unchanged. W tej fiksturze nie występuje Unchanged. Raport nie zawiera samych hashy. Porównanie nie obejmuje ACL, właściciela, czasu modyfikacji ani podkatalogów. Zmiana nazwy może być widoczna jako Removed i Added, nie jako osobna klasa Rename. Hash nie dowodzi autentyczności, jeśli napastnik może zmodyfikować również baseline.

## Pytania i odpowiedzi

**Czy SHA256 szyfruje plik?** Nie, to funkcja skrótu.

**Czy identyczny hash dowodzi uprawnienia autora?** Nie; potrzebne są inne mechanizmy zaufania, np. podpisany baseline.

**Czy zmiana ACL zostanie wykryta?** Nie w tym skrypcie.

**Czy demo testuje Unchanged?** Nie, ta gałąź istnieje w kodzie, lecz fixture nie zawiera niezmienionego pliku.

## Pułapki i plan awaryjny

Przy błędzie dostępu sprawdź wyłącznie katalog konkretnego uruchomienia. Nie uruchamiaj rekursywnego usuwania na innych ścieżkach. Nie zastępuj nieodczytanego pliku pustym hashem. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Kontrola integralności skryptów wdrożeniowych i artefaktów administracyjnych. Produkcyjnie chroń baseline przed modyfikacją, uwzględnij ścieżki względne, politykę reparse points, błędy odczytu oraz audit.
