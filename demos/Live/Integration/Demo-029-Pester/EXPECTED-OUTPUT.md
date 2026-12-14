# Demo 029 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Pester odkrywa i wykonuje siedem testów. Cztery pozytywne i trzy negatywne zgodnie z opisem. Raport: Total=7, Passed=7, Failed=0, Result=Passed, CleanedUp=True. PassThru ogranicza tekstowy output Pester. Czasy i wersja modułu są zmienne.

## Kryteria akceptacji i zmienność

PASS: 7/7, zero Failed, Result=Passed, CleanedUp=True i brak błędu. Brak modułu nie jest PASS. FAIL: mniej testów, jakikolwiek niezaliczony przypadek, błąd lub pozostawiony katalog.

## W razie błędu

Jeśli Pester nie jest dostępny, oznacz demo jako NOT_TESTED, nie instaluj modułu automatycznie. Przy niezaliczonym teście zachowaj komunikat i nie zmieniaj asercji, aby wymusić PASS. Nie szukaj plików po wykonaniu — są celowo usuwane. Zachowaj wyłącznie bezpieczne informacje diagnostyczne; nie oznaczaj niewykonanego testu jako PASS.
