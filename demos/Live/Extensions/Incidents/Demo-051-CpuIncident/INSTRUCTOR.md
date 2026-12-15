# Demo 051 — scenariusz prowadzącego

7 minut. Cel: Oblicz wykorzystanie CPU z dwóch próbek czasu procesora i liczby CPU.

## Harmonogram

- 0–1 min: przedstaw problem i zapytaj uczestników o pierwszą hipotezę.
- 1–3 min: pokaż dane wejściowe i mechanizm: CPU z Get-Process jest kumulacją sekund, nie procentem. Użyj czasu próbki i identyfikacji procesu (PID + StartTime).
- 3–5 min: uruchom skrypt z README; porównaj wynik z EXPECTED-OUTPUT.md.
- 5–6 min: wyjaśnij ograniczenia i różnicę między dowodem a hipotezą.
- 6–7 min: pytanie kontrolne: Czy proces z największą kumulacją CPU jest obecnie najbardziej obciążający? Nie.

## Interpretacja

8 s CPU / 5 s / 4 CPU = 40%; PID reused UNKNOWN. PASS oznacza spełnienie asercji tej fikstury, nie pełną poprawność narzędzia produkcyjnego. Nie deklaruj diagnozy rzeczywistego incydentu na podstawie symulacji.

## Opcjonalny odczyt rzeczywistego Windows LAB

Wyłącznie na zatwierdzonym hoście, jeśli cmdlet jest dostępny. Może ujawnić informacje o środowisku; nie pokazuj ich bez zgody. To dodatkowy odczyt, nie asercja i nie część smoke testu. Błąd dostępu nie oznacza pustego wyniku.

```powershell
function Get-LabCpuSnapshot {
    foreach ($p in Get-Process) {
        try {
            $start = $p.StartTime
            $cpu = $p.CPU
            if ($null -ne $start -and $null -ne $cpu) {
                [pscustomobject]@{Id=$p.Id;Name=$p.ProcessName;Start=$start;Cpu=[double]$cpu}
            }
        } catch { } # inaccessible/exited process omitted, not zero
    }
}
$Timer = [Diagnostics.Stopwatch]::StartNew()
$First = @{}
Get-LabCpuSnapshot | ForEach-Object { $First[$_.Id] = $_ }
Start-Sleep -Seconds 3
$Second = @(Get-LabCpuSnapshot)
$Seconds = $Timer.Elapsed.TotalSeconds
$CpuCount = [Environment]::ProcessorCount
$Rates = foreach ($p in $Second) {
    $old = $First[$p.Id]
    if ($null -ne $old -and $old.Start -eq $p.Start -and $p.Cpu -ge $old.Cpu) {
        [pscustomobject]@{Name=$p.Name;Id=$p.Id;ApproxCpuPercent=[math]::Round(100*($p.Cpu-$old.Cpu)/$Seconds/$CpuCount,2)}
    }
}
$Rates | Sort-Object ApproxCpuPercent -Descending | Select-Object -First 5
```

## Plan awaryjny

W razie błędu pokaż oczekiwany wynik jako przykład, nie jako wynik uruchomienia. Nie obchodź zabezpieczeń i nie modyfikuj produkcji. Przy adaptacji dodaj walidację, limity, obsługę błędów i politykę dostępu.

Pomiar lokalny jest przybliżony: próbki nie są jednoczesne, niedostępne procesy są pomijane, a ProcessorCount odnosi się do procesorów dostępnych dla bieżącego procesu. Nie uruchamiamy generatora obciążenia.
