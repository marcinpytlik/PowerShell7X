# Demo 047 — scenariusz prowadzącego

7 minut. Cel: Agreguj kilka wskaźników z zachowaniem stanu UNKNOWN.

## Harmonogram

- 0–1 min: przedstaw problem i zapytaj uczestników o pierwszą hipotezę.
- 1–3 min: pokaż dane wejściowe i mechanizm: CBS RebootPending, WindowsUpdate RebootRequired i PendingFileRenameOperations to sygnały, nie uniwersalny dowód potrzeby restartu.
- 3–5 min: uruchom skrypt z README; porównaj wynik z EXPECTED-OUTPUT.md.
- 5–6 min: wyjaśnij ograniczenia i różnicę między dowodem a hipotezą.
- 6–7 min: pytanie kontrolne: Czy brak klucza oznacza brak jakiegokolwiek wymaganego restartu? Nie.

## Interpretacja

A PENDING, B NOT_DETECTED, C UNKNOWN. PASS oznacza spełnienie asercji tej fikstury, nie pełną poprawność narzędzia produkcyjnego. Nie deklaruj diagnozy rzeczywistego incydentu na podstawie symulacji.

## Opcjonalny odczyt rzeczywistego Windows LAB

Wyłącznie na zatwierdzonym hoście, jeśli cmdlet jest dostępny. Może ujawnić informacje o środowisku; nie pokazuj ich bez zgody. To dodatkowy odczyt, nie asercja i nie część smoke testu. Błąd dostępu nie oznacza pustego wyniku.

```powershell
$Cbs = Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending' -ErrorAction Stop
$Wu = Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired' -ErrorAction Stop
$SessionManager = Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -ErrorAction Stop
$Rename = $SessionManager.PSObject.Properties['PendingFileRenameOperations']
[pscustomobject]@{
    CBS = $Cbs
    WindowsUpdate = $Wu
    PendingRename = ($null -ne $Rename -and @($Rename.Value | Where-Object { $_ }).Count -gt 0)
}
```

## Plan awaryjny

W razie błędu pokaż oczekiwany wynik jako przykład, nie jako wynik uruchomienia. Nie obchodź zabezpieczeń i nie modyfikuj produkcji. Przy adaptacji dodaj walidację, limity, obsługę błędów i politykę dostępu.

Błąd odczytu należy traktować jako UNKNOWN, nie jako False. To zestaw wskaźników, a nie pełny audyt wszystkich instalatorów.
