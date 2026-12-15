# Demo 048 — scenariusz prowadzącego

7 minut. Cel: Korelacja wyników warstwowych z dwóch punktów obserwacji.

## Harmonogram

- 0–1 min: przedstaw problem i zapytaj uczestników o pierwszą hipotezę.
- 1–3 min: pokaż dane wejściowe i mechanizm: Fikcyjne dowody: DNS działa, TCP z klienta timeout, TCP lokalnie OK, TLS nie testowano. Odróżnij hipotezę od dowodu.
- 3–5 min: uruchom skrypt z README; porównaj wynik z EXPECTED-OUTPUT.md.
- 5–6 min: wyjaśnij ograniczenia i różnicę między dowodem a hipotezą.
- 6–7 min: pytanie kontrolne: Czy lokalny TCP PASS wyklucza awarię sieci klienta? Nie.

## Interpretacja

Hipoteza: ścieżka sieciowa/filtracja; root cause UNKNOWN. PASS oznacza spełnienie asercji tej fikstury, nie pełną poprawność narzędzia produkcyjnego. Nie deklaruj diagnozy rzeczywistego incydentu na podstawie symulacji.

## Plan awaryjny

W razie błędu pokaż oczekiwany wynik jako przykład, nie jako wynik uruchomienia. Nie obchodź zabezpieczeń i nie modyfikuj produkcji. Przy adaptacji dodaj walidację, limity, obsługę błędów i politykę dostępu.
