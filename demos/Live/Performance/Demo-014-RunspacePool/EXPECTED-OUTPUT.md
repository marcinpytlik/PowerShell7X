# Demo 014 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Sześć liczb, kolejno 1, 4, 9, 16, 25, 36. Kolejność wynika z odbierania wyników według listy workerów. Nie ma raportu czasu ani osobnego komunikatu potwierdzającego Dispose; cleanup wynika z kodu finally.

## Kryteria akceptacji i zmienność

PASS: sześć dokładnych wartości w oczekiwanej kolejności, bez nieobsłużonego błędu. Dodatkowa asercja z INSTRUCTOR.md sprawdza liczność i wartości. Nie oznaczaj rzeczywistej maksymalnej współbieżności ani zwolnienia wszystkich zasobów jako niezależnie zmierzonego wyniku. FAIL: brak wartości, inna kolejność/wartość lub błąd workera.

## W razie błędu

Jeżeli pojawi się wyjątek, pokaż jego kontekst i blok finally, nie wyłączaj HadErrors. Nie uruchamiaj wersji bez Dispose. W razie zawieszenia nie twierdź, że skrypt ma timeout; przerwij własną demonstrację. Zachowaj komunikat diagnostyczny bez prywatnych danych środowiska; nie oznaczaj niewykonanego testu jako PASS.
