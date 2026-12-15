# Demo 042 — scenariusz prowadzącego

7 minut. Cel: Kopiuj do staging, zweryfikuj hash, dopiero potem opublikuj plik docelowy.

## Harmonogram

- 0–1 min: przedstaw problem i zapytaj uczestników o pierwszą hipotezę.
- 1–3 min: pokaż dane wejściowe i mechanizm: Copy-Item, Get-FileHash, Move-Item, finally. Lokalna fikstura nie dowodzi atomowości na SMB ani odporności na awarie.
- 3–5 min: uruchom skrypt z README; porównaj wynik z EXPECTED-OUTPUT.md.
- 5–6 min: wyjaśnij ograniczenia i różnicę między dowodem a hipotezą.
- 6–7 min: pytanie kontrolne: Czy sukces Copy-Item dowodzi zgodności zawartości? Nie.

## Interpretacja

TransferVerified=True, CorruptionRejected=True, FinalExists=True. PASS oznacza spełnienie asercji tej fikstury, nie pełną poprawność narzędzia produkcyjnego. Nie deklaruj diagnozy rzeczywistego incydentu na podstawie symulacji.

## Plan awaryjny

W razie błędu pokaż oczekiwany wynik jako przykład, nie jako wynik uruchomienia. Nie obchodź zabezpieczeń i nie modyfikuj produkcji. Przy adaptacji dodaj walidację, limity, obsługę błędów i politykę dostępu.
