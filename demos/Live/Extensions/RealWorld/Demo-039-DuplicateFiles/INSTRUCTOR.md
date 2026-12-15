# Demo 039 — scenariusz prowadzącego

7 minut. Cel: Wstępnie grupuj rozmiary, potem haszuj tylko kandydatów; niczego nie usuwaj.

## Harmonogram

- 0–1 min: przedstaw problem i zapytaj uczestników o pierwszą hipotezę.
- 1–3 min: pokaż dane wejściowe i mechanizm: Rozmiar nie dowodzi identyczności; SHA256 potwierdza zgodność z bardzo wysokim prawdopodobieństwem. Hardlinki/sparse wymagają dodatkowej kontroli.
- 3–5 min: uruchom skrypt z README; porównaj wynik z EXPECTED-OUTPUT.md.
- 5–6 min: wyjaśnij ograniczenia i różnicę między dowodem a hipotezą.
- 6–7 min: pytanie kontrolne: Dlaczego nie liczyć hashy każdego pliku? Koszt I/O.

## Interpretacja

Dwie identyczne kopie, 4 bajty teoretycznej oszczędności; 3 pliki haszowane z 4. PASS oznacza spełnienie asercji tej fikstury, nie pełną poprawność narzędzia produkcyjnego. Nie deklaruj diagnozy rzeczywistego incydentu na podstawie symulacji.

## Plan awaryjny

W razie błędu pokaż oczekiwany wynik jako przykład, nie jako wynik uruchomienia. Nie obchodź zabezpieczeń i nie modyfikuj produkcji. Przy adaptacji dodaj walidację, limity, obsługę błędów i politykę dostępu.
