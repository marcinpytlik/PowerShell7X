# Demo 006 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Pierwszy obiekt: DailyGB=25, Days=30, TotalGB=750. Następnie tekst kontrolowanego błędu walidacji DailyGB=0. Próby dodatkowe z INSTRUCTOR.md: 1 × 1 = 1; 10000 × 365 = 3650000; Days=366 odrzucone.

## Kryteria akceptacji i zmienność

PASS: dokładnie jeden obiekt kalkulacji w podstawowym scenariuszu, poprawne wartości i komunikat odrzucenia zera; skrypt kończy się bez nieobsłużonego wyjątku. Treść błędu zależy od języka/runtime. Dodatkowe próby są rozszerzeniem instruktorskim, nie wynikiem podstawowego skryptu. FAIL: błędna kalkulacja, zaakceptowanie zera lub nieobsłużony wyjątek.

## W razie błędu

Jeżeli pojawi się monit o parametr, przerwij go i podaj DailyGB jawnie. Nie zmieniaj zakresów, żeby wymusić PASS. Dodatkowe próby wykonuj w bloku &, nie pozostawiaj funkcji w globalnym zakresie. Zachowaj komunikat diagnostyczny bez prywatnych danych środowiska; nie oznaczaj niewykonanego testu jako PASS.
