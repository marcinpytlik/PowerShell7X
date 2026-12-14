# Demo 008 — Obsługa błędów i finally

Czas: 7 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik rozróżnia zapis błędu, jego wyświetlenie i przerwanie wykonania oraz potrafi użyć ErrorVariable, catch i finally.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. Skrypt wskazuje losową, nieistniejącą ścieżkę pod katalogiem tymczasowym. Nie tworzy i nie usuwa plików. Nie kieruj go na istniejący zasób.

## Harmonogram

- 0–1 min — zapytaj, czy brak czerwonego komunikatu oznacza sukces.
- 1–2 min — omów ErrorActionPreference i lokalne ErrorAction.
- 2–3 min — pokaż SilentlyContinue oraz ErrorVariable captured.
- 3–5 min — uruchom skrypt; odczytaj liczbę błędów, typ wyjątku i FullyQualifiedErrorId.
- 5–6 min — pokaż finally i omów nieobsłużone wyjątki.
- 6–7 min — zapytaj o zasady logowania i propagacji błędów.

## Polecenia na żywo

```powershell
./Demo.ps1
& {
    $missing = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
    Get-Item -LiteralPath $missing -ErrorAction SilentlyContinue -ErrorVariable captured
    $captured | Select-Object FullyQualifiedErrorId,CategoryInfo
}
```

Pierwsze wywołanie jest właściwą demonstracją. Dalsze polecenia są opcjonalnym rozszerzeniem instruktorskim.

## Omówienie kodu

Get-Item dla brakującej ścieżki zwykle zgłasza błąd nieterminujący. Lokalny SilentlyContinue nadpisuje Stop dla tego wywołania, a ErrorVariable przechwytuje rekord błędu. ErrorAction Stop przy drugim wywołaniu eskaluje błąd do obsługi przez catch. $_ w catch jest ErrorRecord; Exception i FullyQualifiedErrorId służą diagnostyce. finally wykonuje się po try/catch w normalnym przebiegu obsługi wyjątków; nie jest gwarancją sprzątania po brutalnym zakończeniu procesu.

## Pytania i odpowiedzi

**Czy SilentlyContinue oznacza, że operacja się udała?** Nie.

**Czy catch przechwytuje każdy błąd nieterminujący?** Nie, musi wystąpić błąd terminujący w chronionym zakresie.

**Czy finally naprawia błąd?** Nie, wykonuje kod końcowy; decyzja o ponowieniu lub propagacji jest osobna.

## Pułapki i plan awaryjny

Jeśli losowa ścieżka niespodziewanie istnieje, wygeneruj nową; nie usuwaj istniejącego pliku. Porównuj klasę i identyfikator błędu, nie lokalizowany komunikat. Nie ustawiaj globalnego SilentlyContinue. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Health check i automatyzacja DBA: odróżnianie braku zasobu od awarii oraz zapisywanie kontekstu błędu bez ujawniania danych poufnych.
