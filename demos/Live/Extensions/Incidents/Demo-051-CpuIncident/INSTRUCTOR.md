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
Get-Process | Sort-Object CPU -Descending | Select-Object -First 5 Name,Id,CPU
```

## Plan awaryjny

W razie błędu pokaż oczekiwany wynik jako przykład, nie jako wynik uruchomienia. Nie obchodź zabezpieczeń i nie modyfikuj produkcji. Przy adaptacji dodaj walidację, limity, obsługę błędów i politykę dostępu.
