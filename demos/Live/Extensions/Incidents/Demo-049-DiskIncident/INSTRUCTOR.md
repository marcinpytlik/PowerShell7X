# Demo 049 — scenariusz prowadzącego

7 minut. Cel: Porównaj dwie migawki, znajdź dominujący przyrost, nie kasuj danych.

## Harmonogram

- 0–1 min: przedstaw problem i zapytaj uczestników o pierwszą hipotezę.
- 1–3 min: pokaż dane wejściowe i mechanizm: Zmiana wolnego miejsca i przyrosty katalogów; niepełna inwentaryzacja może pozostawić różnicę niewyjaśnioną.
- 3–5 min: uruchom skrypt z README; porównaj wynik z EXPECTED-OUTPUT.md.
- 5–6 min: wyjaśnij ograniczenia i różnicę między dowodem a hipotezą.
- 6–7 min: pytanie kontrolne: Czy największy katalog jest automatycznie przyczyną? Nie, liczy się zmiana.

## Interpretacja

Spadek wolnego 80 GiB, Logs +70, Temp +5, niewyjaśnione 5. PASS oznacza spełnienie asercji tej fikstury, nie pełną poprawność narzędzia produkcyjnego. Nie deklaruj diagnozy rzeczywistego incydentu na podstawie symulacji.

## Plan awaryjny

W razie błędu pokaż oczekiwany wynik jako przykład, nie jako wynik uruchomienia. Nie obchodź zabezpieczeń i nie modyfikuj produkcji. Przy adaptacji dodaj walidację, limity, obsługę błędów i politykę dostępu.
