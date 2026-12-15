# Demo 036 — scenariusz prowadzącego

7 minut. Cel: Porównaj oczekiwane okno wykonania i rzeczywistą historię, zamiast polegać na samym LastTaskResult.

## Harmonogram

- 0–1 min: przedstaw problem i zapytaj uczestników o pierwszą hipotezę.
- 1–3 min: pokaż dane wejściowe i mechanizm: Ustal stały czas obserwacji, oddziel NEVER/MISSED/RUNNING/FAILED/SUCCESS; zero nie jest sukcesem, jeśli zadanie nie wykonało się.
- 3–5 min: uruchom skrypt z README; porównaj wynik z EXPECTED-OUTPUT.md.
- 5–6 min: wyjaśnij ograniczenia i różnicę między dowodem a hipotezą.
- 6–7 min: pytanie kontrolne: Czy kod 0 dowodzi wykonania dzisiejszego zadania? Nie.

## Interpretacja

Backup SUCCESS; Export FAILED; Replication MISSED; NewTask NEVER; Active RUNNING. PASS oznacza spełnienie asercji tej fikstury, nie pełną poprawność narzędzia produkcyjnego. Nie deklaruj diagnozy rzeczywistego incydentu na podstawie symulacji.

## Opcjonalny odczyt rzeczywistego Windows LAB

Wyłącznie na zatwierdzonym hoście, jeśli cmdlet jest dostępny. Może ujawnić informacje o środowisku; nie pokazuj ich bez zgody. To dodatkowy odczyt, nie asercja i nie część smoke testu. Błąd dostępu nie oznacza pustego wyniku.

```powershell
Get-ScheduledTask | Select-Object -First 5 | ForEach-Object { Get-ScheduledTaskInfo -InputObject $_ }
```

## Plan awaryjny

W razie błędu pokaż oczekiwany wynik jako przykład, nie jako wynik uruchomienia. Nie obchodź zabezpieczeń i nie modyfikuj produkcji. Przy adaptacji dodaj walidację, limity, obsługę błędów i politykę dostępu.
