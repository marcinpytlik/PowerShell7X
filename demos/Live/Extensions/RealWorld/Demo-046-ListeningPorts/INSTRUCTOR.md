# Demo 046 — scenariusz prowadzącego

7 minut. Cel: Porównaj nasłuchy z baseline; odróżnij loopback od wildcard.

## Harmonogram

- 0–1 min: przedstaw problem i zapytaj uczestników o pierwszą hipotezę.
- 1–3 min: pokaż dane wejściowe i mechanizm: Get-NetTCPConnection -State Listen, OwningProcess, snapshot i baseline. PID może zostać ponownie użyty; nasłuch nie dowodzi dostępności przez firewall.
- 3–5 min: uruchom skrypt z README; porównaj wynik z EXPECTED-OUTPUT.md.
- 5–6 min: wyjaśnij ograniczenia i różnicę między dowodem a hipotezą.
- 6–7 min: pytanie kontrolne: Czy 0.0.0.0 oznacza dostęp z Internetu? Nie, zależy od sieci i zapory.

## Interpretacja

1433 APPROVED, 8080 APPROVED, 8443 NEW. PASS oznacza spełnienie asercji tej fikstury, nie pełną poprawność narzędzia produkcyjnego. Nie deklaruj diagnozy rzeczywistego incydentu na podstawie symulacji.

## Opcjonalny odczyt rzeczywistego Windows LAB

Wyłącznie na zatwierdzonym hoście, jeśli cmdlet jest dostępny. Może ujawnić informacje o środowisku; nie pokazuj ich bez zgody. To dodatkowy odczyt, nie asercja i nie część smoke testu. Błąd dostępu nie oznacza pustego wyniku.

```powershell
$Processes = @{}
Get-Process | ForEach-Object { $Processes[[int]$_.Id] = $_.ProcessName }
Get-NetTCPConnection -State Listen -ErrorAction Stop |
    Select-Object LocalAddress,LocalPort,OwningProcess,@{
        n='ProcessName'; e={ $Processes[[int]$_.OwningProcess] ?? 'UNKNOWN' }
    } | Sort-Object LocalPort
```

## Plan awaryjny

W razie błędu pokaż oczekiwany wynik jako przykład, nie jako wynik uruchomienia. Nie obchodź zabezpieczeń i nie modyfikuj produkcji. Przy adaptacji dodaj walidację, limity, obsługę błędów i politykę dostępu.
