# Demo 052 — scenariusz prowadzącego

7 minut. Cel: Zestaw konfigurację przed i po, koreluj z czasem błędu i przygotuj propozycję rollback.

## Harmonogram

- 0–1 min: przedstaw problem i zapytaj uczestników o pierwszą hipotezę.
- 1–3 min: pokaż dane wejściowe i mechanizm: Zmiana portu, kontrola stanu usługi i endpointu; nie wykonuj automatycznego rollback.
- 3–5 min: uruchom skrypt z README; porównaj wynik z EXPECTED-OUTPUT.md.
- 5–6 min: wyjaśnij ograniczenia i różnicę między dowodem a hipotezą.
- 6–7 min: pytanie kontrolne: Czy korelacja czasowa dowodzi przyczyny? Nie, potrzebny kontrolowany test.

## Interpretacja

Port 8080→8081; podejrzenie CONFIG_DRIFT; root cause UNKNOWN. PASS oznacza spełnienie asercji tej fikstury, nie pełną poprawność narzędzia produkcyjnego. Nie deklaruj diagnozy rzeczywistego incydentu na podstawie symulacji.

## Plan awaryjny

W razie błędu pokaż oczekiwany wynik jako przykład, nie jako wynik uruchomienia. Nie obchodź zabezpieczeń i nie modyfikuj produkcji. Przy adaptacji dodaj walidację, limity, obsługę błędów i politykę dostępu.
