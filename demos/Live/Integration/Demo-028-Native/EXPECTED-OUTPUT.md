# Demo 028 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Pierwszy tekst: Exit code: 7. Drugi: komunikat przechwyconego błędu procesu natywnego z kodem 7. Opcjonalnie wersje git i docker, jeżeli polecenia są dostępne. Dodatkowy przykład zwraca Child exit code: 7.

## Kryteria akceptacji i zmienność

PASS: pierwsze wywołanie kontynuuje wykonanie i raportuje 7, drugie trafia do catch, bez nieobsłużonego błędu. Nie wymagaj konkretnego języka komunikatu ani obecności opcjonalnych narzędzi. FAIL: brak oczekiwanego kodu lub brak obsługi drugiego niepowodzenia.

## W razie błędu

Gdy git lub docker nie są dostępne, pomiń ich wersje; to opcjonalne ścieżki. Przy innym zachowaniu sprawdź wersję pwsh i oba ustawienia preference. Nie wyłączaj globalnie obsługi błędów dla całej sesji. Zachowaj wyłącznie bezpieczne informacje diagnostyczne; nie oznaczaj niewykonanego testu jako PASS.
