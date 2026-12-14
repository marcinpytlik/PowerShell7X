# Demo 023 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

CheckedAt i WarningDays=30, dwa magazyny Cert:\CurrentUser\My oraz Cert:\LocalMachine\Root. Cztery FixtureChecks: Expired, NotYetValid, ExpiringSoon, ValidByDate; Expected=Actual i Passed=True dla każdego. Wartości Count i Summary zależą od instalacji. Domyślnie brak Subject i Thumbprint w rekordach.

## Kryteria akceptacji i zmienność

PASS: dwa magazyny, liczność Certificates zgodna z Count, suma Summary zgodna z Count (pusty magazyn dopuszczalny), cztery poprawne fixtures, brak identyfikatorów w domyślnym raporcie i brak błędu. Nie wymagaj konkretnej liczby certyfikatów ani klas w magazynach. FAIL: błędna klasyfikacja lub błąd odczytu. ValidByDate nie stanowi dowodu zaufania.

## W razie błędu

Przy błędzie providera nie zmieniaj ACL i nie importuj certyfikatów. Jeżeli nie ma certyfikatów w konkretnej klasie, pokaż deterministyczne fixtures. Nie wymuszaj identyfikacji na publicznym ekranie. Zachowaj wyłącznie bezpieczne informacje diagnostyczne; nie oznaczaj niewykonanego testu jako PASS.
