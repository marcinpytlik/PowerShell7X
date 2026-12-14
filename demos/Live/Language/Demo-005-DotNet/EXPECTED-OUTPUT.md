# Demo 005 — Oczekiwane wyniki

Baseline kodu: b1255f94. Poniżej kontrakt i przykładowa interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Pierwszy wynik: 64 wielkie znaki hex SHA256 dla UTF-8 tekstu PowerShell. Drugi: UG93ZXJTaGVsbA==. Trzeci: dodatnia liczba Stopwatch.Frequency.

## Kryteria akceptacji i zmienność

Skrót i Base64 są deterministyczne dla tych bajtów; częstotliwość zależy od środowiska. PASS: zgodne kodowanie, format skrótu i dodatnia częstotliwość. FAIL: wyjątek lub błędna reprezentacja.

## W razie błędu

Jeżeli metoda niedostępna, sprawdź runtime z Demo 001. Nie pokazuj prawdziwych sekretów jako danych wejściowych. Zachowaj komunikat błędu bez prywatnych danych środowiska i nie oznaczaj niewykonanego testu jako PASS.
