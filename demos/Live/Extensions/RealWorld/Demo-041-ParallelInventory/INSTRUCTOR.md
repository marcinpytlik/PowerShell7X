# Demo 041 — scenariusz prowadzącego

7 minut. Cel: Zbierz cztery rekordy symulowanych hostów z limitem współbieżności, zachowaj błędy jako dane.

## Harmonogram

- 0–1 min: przedstaw problem i zapytaj uczestników o pierwszą hipotezę.
- 1–3 min: pokaż dane wejściowe i mechanizm: ForEach-Object -Parallel, ThrottleLimit 2, try/catch per host, agregacja po zakończeniu. Nie łączy się z siecią.
- 3–5 min: uruchom skrypt z README; porównaj wynik z EXPECTED-OUTPUT.md.
- 5–6 min: wyjaśnij ograniczenia i różnicę między dowodem a hipotezą.
- 6–7 min: pytanie kontrolne: Czy brak odpowiedzi należy zamienić na zero? Nie, zachowaj UNKNOWN/FAILED.

## Interpretacja

3 OK, 1 FAILED, 4 rekordy. PASS oznacza spełnienie asercji tej fikstury, nie pełną poprawność narzędzia produkcyjnego. Nie deklaruj diagnozy rzeczywistego incydentu na podstawie symulacji.

## Plan awaryjny

W razie błędu pokaż oczekiwany wynik jako przykład, nie jako wynik uruchomienia. Nie obchodź zabezpieczeń i nie modyfikuj produkcji. Przy adaptacji dodaj walidację, limity, obsługę błędów i politykę dostępu.
