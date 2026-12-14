# Demo 009 — ShouldProcess, WhatIf i Confirm

Czas: 6 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik potrafi rozpoznać bezpieczną symulację operacji modyfikującej oraz odróżnić ją od faktycznej zmiany.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. Demo tworzy własny unikalny katalog tymczasowy i sample.txt. Nie przekazuj ścieżek do rzeczywistych plików. Funkcja demonstracyjna sama nie ogranicza dowolnej ścieżki do katalogu LAB.

## Harmonogram

- 0–1 min — zapytaj, jak zweryfikować operację usunięcia bez usuwania.
- 1–2 min — pokaż SupportsShouldProcess i wywołanie ShouldProcess.
- 2–4 min — uruchom Demo.ps1: WhatIf, Test-Path, faktyczne usunięcie, Test-Path.
- 4–5 min — omów Confirm:$false i różnicę między zgodą a walidacją celu.
- 5–6 min — omów cleanup oraz granice bezpieczeństwa.

## Polecenia na żywo

```powershell
./Demo.ps1
Get-Help Remove-Item -Parameter WhatIf
Get-Help Remove-Item -Parameter Confirm
```

Pierwsze wywołanie jest właściwą demonstracją. Dalsze polecenia są opcjonalnym rozszerzeniem instruktorskim.

## Omówienie kodu

SupportsShouldProcess dodaje obsługę WhatIf i Confirm do zaawansowanej funkcji. ShouldProcess otrzymuje cel i opis akcji, a Remove-Item uruchamia się wyłącznie po zwróceniu true. WhatIf symuluje tylko operację objętą ShouldProcess, nie cały skrypt: utworzenie fixture i końcowy cleanup nadal występują. Confirm:$false wyłącza monit tej operacji; nie nadaje uprawnień ani nie weryfikuje ścieżki. LiteralPath unika interpretowania wildcardów.

## Pytania i odpowiedzi

**Czy WhatIf tworzy kopię zapasową?** Nie.

**Czy WhatIf automatycznie chroni każdą instrukcję funkcji?** Nie, kod musi prawidłowo respektować ShouldProcess.

**Czy Confirm:$false nadaje uprawnienia?** Nie, tylko wyłącza potwierdzenie.

## Pułapki i plan awaryjny

Nie powtarzaj usuwania na ręcznie wybranej ścieżce. W razie błędu sprawdź tylko unikalny katalog utworzony przez demo. Nie wyłączaj globalnie ConfirmPreference. Upewnij się, że nie pozostał katalog testowy. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Bezpieczne operacje administracyjne, retencja i automatyzacja zmian. W produkcji dodatkowo wymagaj walidacji dozwolonych ścieżek i odpowiednich uprawnień.
