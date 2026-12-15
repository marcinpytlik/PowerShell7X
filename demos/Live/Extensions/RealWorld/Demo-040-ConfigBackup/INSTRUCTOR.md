# Demo 040 — scenariusz prowadzącego

7 minut. Cel: Zrób kopię fikcyjnej konfiguracji, manifest i kontrolę przywracalności.

## Harmonogram

- 0–1 min: przedstaw problem i zapytaj uczestników o pierwszą hipotezę.
- 1–3 min: pokaż dane wejściowe i mechanizm: Copy-Item, SHA256, ConvertTo-Json, odtworzenie i porównanie. Manifest nie jest podpisany; backup nie jest kopią spójną aplikacyjnie.
- 3–5 min: uruchom skrypt z README; porównaj wynik z EXPECTED-OUTPUT.md.
- 5–6 min: wyjaśnij ograniczenia i różnicę między dowodem a hipotezą.
- 6–7 min: pytanie kontrolne: Czy wykonana kopia jest sprawdzonym backupem? Dopiero test odtworzenia zwiększa pewność.

## Interpretacja

2 pliki, 2 zweryfikowane, uszkodzenie wykryte. PASS oznacza spełnienie asercji tej fikstury, nie pełną poprawność narzędzia produkcyjnego. Nie deklaruj diagnozy rzeczywistego incydentu na podstawie symulacji.

## Plan awaryjny

W razie błędu pokaż oczekiwany wynik jako przykład, nie jako wynik uruchomienia. Nie obchodź zabezpieczeń i nie modyfikuj produkcji. Przy adaptacji dodaj walidację, limity, obsługę błędów i politykę dostępu.
