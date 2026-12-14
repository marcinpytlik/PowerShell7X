# Demo 001 — Runtime i edycje

Czas: 5 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Windows PowerShell 5.1 i PowerShell 7 mogą współistnieć; nazwa programu nie jest wersją runtime.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji, lokalna sesja laboratoryjna. Sprawdź wcześniej `pwsh -NoProfile -File ./Demo.ps1`. Nie zmieniaj konfiguracji produkcyjnej.

## Harmonogram

- 0–1 min: zapytaj, czym różnią się powershell.exe i pwsh.exe.
- 1–2 min: pokaż PSVersion, PSEdition, Platform i OS w tabeli wersji.
- 2–4 min: uruchom Demo.ps1; wskaż FrameworkDescription i, na Windows, drugą tabelę z procesu powershell.exe.
- 4–5 min: omów zgodność modułów i wybór hosta.

## Polecenia na żywo

```powershell
./Demo.ps1
$PSVersionTable; [System.Runtime.InteropServices.RuntimeInformation]::FrameworkDescription
```

## Omówienie kodu

$PSVersionTable jest słownikiem metadanych bieżącej sesji. FrameworkDescription pochodzi z .NET. Operator & uruchamia osobny proces; -NoProfile ogranicza wpływ profilu. Warunek $IsWindows oraz Get-Command chronią opcjonalną ścieżkę.

## Pytania i odpowiedzi

Czy instalacja 7 zastępuje 5.1? Nie. Czy PSEdition identyfikuje dokładną wersję .NET? Nie, służy do tego FrameworkDescription.

## Pułapki i plan awaryjny

Nie zakładaj obecności powershell.exe poza Windows. Jeśli go brak, pokaż tylko pierwszą tabelę. Nie instaluj nic podczas demo. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Dobór hosta do jobów administracyjnych i preflight modułów.
