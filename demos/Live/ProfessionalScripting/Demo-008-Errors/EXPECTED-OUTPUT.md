# Demo 008 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Captured errors: 1; następnie typ wyjątku (typowo System.Management.Automation.ItemNotFoundException), FullyQualifiedErrorId związany z brakiem ścieżki (typowo PathNotFound,Microsoft.PowerShell.Commands.GetItemCommand) oraz finally executed. Pierwsze Get-Item nie wypisuje czerwonego błędu w zwykłym przebiegu.

## Kryteria akceptacji i zmienność

PASS: jeden przechwycony rekord pierwszej operacji, wejście do catch drugiej i finally executed. Dokładny tekst i identyfikator mogą zależeć od providera/runtime; sprawdź, czy dotyczą brakującej ścieżki. FAIL: brak przechwycenia, brak finally lub nieobsłużony wyjątek.

## W razie błędu

Jeśli losowa ścieżka niespodziewanie istnieje, wygeneruj nową; nie usuwaj istniejącego pliku. Porównuj klasę i identyfikator błędu, nie lokalizowany komunikat. Nie ustawiaj globalnego SilentlyContinue. Zachowaj komunikat diagnostyczny bez prywatnych danych środowiska; nie oznaczaj niewykonanego testu jako PASS.
