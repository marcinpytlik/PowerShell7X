# Demo 020 — File Retention — bezpieczne usuwanie plików

Czas: 6 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik potrafi wybrać pliki według wieku modyfikacji, przeprowadzić WhatIf i zweryfikować zachowanie pliku nieobjętego retencją.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. Skrypt sam tworzy unikalny katalog tymczasowy i dwa pliki .log. Nie przekazuj produkcyjnych ścieżek. Wymagany zapis w lokalnym katalogu tymczasowym.

## Harmonogram

- 0–1 min — zapytaj, czy retencja dotyczy czasu utworzenia czy modyfikacji.
- 1–2 min — pokaż old.log, new.log oraz zmianę LastWriteTime na 31 dni wstecz.
- 2–4 min — uruchom Demo.ps1, pokaż WhatIf i wynik po usunięciu.
- 4–5 min — omów granicę -lt oraz brak rekursji w wyborze plików.
- 5–6 min — omów cleanup i dodatkowe zabezpieczenia produkcyjne.

## Polecenia na żywo

```powershell
$before = @(Get-ChildItem -LiteralPath ([IO.Path]::GetTempPath()) -Directory -Filter 'SQLManiak-Demo-*' | Select-Object -ExpandProperty FullName)
$r = @(./Demo.ps1)
$r | Select-Object Name,LastWriteTime
if ($r.Count -ne 1 -or $r[0].Name -ne 'new.log') { throw 'Retention verification failed' }
$after = @(Get-ChildItem -LiteralPath ([IO.Path]::GetTempPath()) -Directory -Filter 'SQLManiak-Demo-*' | Select-Object -ExpandProperty FullName)
@($after | Where-Object { $_ -notin $before }).Count
```

Polecenia uzupełniające służą interpretacji lub dodatkowej kontroli instruktorskiej.

## Omówienie kodu

Skrypt tworzy old.log i new.log, zmienia LastWriteTime starego pliku na 31 dni przed bieżącym czasem. Get-ChildItem -File -Filter '*.log' ogranicza wybór do plików w tym katalogu bez rekursji. Where-Object LastWriteTime -lt (Get-Date).AddDays(-30) wybiera pliki starsze niż granica, nie równe jej w momencie porównania. Granica jest obliczana podczas filtrowania; dla produkcji wyznacz ją raz i rozważ UTC. Wybrane obiekty trafiają najpierw do Remove-Item -WhatIf, następnie do rzeczywistego Remove-Item -Confirm:$false. WhatIf nie jest rezerwacją pliku ani ochroną przed zmianą między wyborem a usunięciem. Get-ChildItem zwraca pozostały plik, a finally usuwa cały katalog fixture. Zwrócony obiekt new.log jest migawką; po zakończeniu plik już nie istnieje.

## Pytania i odpowiedzi

**Czy retencja korzysta z CreationTime?** Nie, z LastWriteTime.

**Czy plik dokładnie na granicy jest wybrany?** Operator -lt oznacza ściśle wcześniejszą datę w momencie porównania.

**Czy WhatIf blokuje późniejsze usunięcie?** Nie, symuluje konkretne wywołanie.

**Czy można użyć tej reguły do usuwania backupów SQL?** Nie bez sprawdzenia łańcuchów FULL/DIFF/LOG, polityki odzyskiwania i potwierdzonych kopii.

## Pułapki i plan awaryjny

Przy niepowodzeniu nie wykonuj ręcznego rekursywnego usuwania szerokiej ścieżki. Sprawdź wyłącznie katalog konkretnego uruchomienia. Nie usuwaj innych katalogów SQLManiak-Demo-* ani prawdziwych logów. Jeśli porównanie zasobów wskazuje nowy katalog, wyjaśnij jego pochodzenie przed cleanup. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Retencja własnych raportów i plików roboczych z jawnie ograniczonym katalogiem. Produkcyjnie wymagaj walidacji ścieżki, obsługi reparse points, stabilnej granicy czasu, polityki audytu i ochrony przed równoległymi zmianami.
