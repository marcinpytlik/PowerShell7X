# Demo 038 — scenariusz prowadzącego

7 minut. Cel: Znajdź największe pliki bez skanowania dysku produkcyjnego.

## Harmonogram

- 0–1 min: przedstaw problem i zapytaj uczestników o pierwszą hipotezę.
- 1–3 min: pokaż dane wejściowe i mechanizm: Get-ChildItem -File, Sort-Object Length, Select-Object; pliki są tworzone tylko w unikalnym katalogu.
- 3–5 min: uruchom skrypt z README; porównaj wynik z EXPECTED-OUTPUT.md.
- 5–6 min: wyjaśnij ograniczenia i różnicę między dowodem a hipotezą.
- 6–7 min: pytanie kontrolne: Czy długość pliku odpowiada alokacji na dysku? Nie zawsze (sparse/compression).

## Interpretacja

large.bin 8192 B; medium.bin 4096 B; small.bin 1024 B. PASS oznacza spełnienie asercji tej fikstury, nie pełną poprawność narzędzia produkcyjnego. Nie deklaruj diagnozy rzeczywistego incydentu na podstawie symulacji.

## Opcjonalny odczyt rzeczywistego Windows LAB

Wyłącznie na zatwierdzonym hoście, jeśli cmdlet jest dostępny. Może ujawnić informacje o środowisku; nie pokazuj ich bez zgody. To dodatkowy odczyt, nie asercja i nie część smoke testu. Błąd dostępu nie oznacza pustego wyniku.

```powershell
Get-ChildItem -LiteralPath $env:TEMP -File -ErrorAction Stop | Sort-Object Length -Descending | Select-Object -First 10 Name,Length
```

## Plan awaryjny

W razie błędu pokaż oczekiwany wynik jako przykład, nie jako wynik uruchomienia. Nie obchodź zabezpieczeń i nie modyfikuj produkcji. Przy adaptacji dodaj walidację, limity, obsługę błędów i politykę dostępu.
