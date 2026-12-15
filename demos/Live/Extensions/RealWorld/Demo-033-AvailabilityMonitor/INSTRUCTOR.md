# Demo 033 — scenariusz prowadzącego

7 minut. Cel: Rozdziel rozwiązanie nazwy, ICMP i TCP; lokalny listener jest kontrolowanym punktem odniesienia.

## Harmonogram

- 0–1 min: przedstaw problem i zapytaj uczestników o pierwszą hipotezę.
- 1–3 min: pokaż dane wejściowe i mechanizm: DNS localhost, Ping, TcpListener, TcpClient, SocketErrorCode. ICMP nie rozstrzyga dostępności TCP; loopback nie bada routera.
- 3–5 min: uruchom skrypt z README; porównaj wynik z EXPECTED-OUTPUT.md.
- 5–6 min: wyjaśnij ograniczenia i różnicę między dowodem a hipotezą.
- 6–7 min: pytanie kontrolne: Czy otwarty port dowodzi działania aplikacji? Nie, potrzebujemy testu protokołu.

## Interpretacja

Open=PASS, Closed=ConnectionRefused; ICMP informacyjny. PASS oznacza spełnienie asercji tej fikstury, nie pełną poprawność narzędzia produkcyjnego. Nie deklaruj diagnozy rzeczywistego incydentu na podstawie symulacji.

## Plan awaryjny

W razie błędu pokaż oczekiwany wynik jako przykład, nie jako wynik uruchomienia. Nie obchodź zabezpieczeń i nie modyfikuj produkcji. Przy adaptacji dodaj walidację, limity, obsługę błędów i politykę dostępu.
