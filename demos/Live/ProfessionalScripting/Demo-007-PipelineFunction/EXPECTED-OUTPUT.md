# Demo 007 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Pełny przebieg: begin, pięć obiektów Value/Square (1/1, 2/4, 3/9, 4/16, 5/25), end: 5, clean. Skrócony przebieg: begin, jeden obiekt 1/1, clean; bez end. Dodatkowy przykład 2..4 zwraca trzy obiekty i end: 3.

## Kryteria akceptacji i zmienność

PASS: poprawne wartości, dwa znaczniki begin i clean w podstawowym demo, dokładnie jeden end: 5. Format i moment wyświetlania tabel zależą od hosta. FAIL: brak clean przy skróceniu, niepoprawne kwadraty lub nieobsłużony wyjątek.

## W razie błędu

Jeżeli tabela utrudnia odczyt kolejności, skup się na znacznikach begin/end/clean i liczbie zwróconych obiektów. Nie wyciągaj wniosków z samej kolejności renderowania tabeli. Nie zamieniaj skróconego pipeline na wcześniejsze materializowanie całej tablicy. Zachowaj komunikat diagnostyczny bez prywatnych danych środowiska; nie oznaczaj niewykonanego testu jako PASS.
