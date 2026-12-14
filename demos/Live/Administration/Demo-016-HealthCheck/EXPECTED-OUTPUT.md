# Demo 016 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Obiekt PassThru zawiera OS (Caption, Version, LastBoot), Memory (TotalGiB, FreeGiB, UsedPercent), CPU (Name, LogicalProcessors, LoadPercent), Disks (Drive, SizeGiB, FreeGiB, FreePercent) i Processes (Name, Id, WorkingSetMiB). Konsola wyświetla pięć sekcji. Liczba procesów nie przekracza pięciu; dyski i CPU zależą od środowiska.

## Kryteria akceptacji i zmienność

PASS: wszystkie pięć sekcji, dodatnia pamięć całkowita przed zaokrągleniem, wolna pamięć w zakresie 0..TotalGiB, UsedPercent 0..100, prawidłowe jednostki, maksymalnie pięć procesów, brak nieobsłużonego błędu. FreePercent dla dostępnych poprawnych danych powinien być 0..100; null oznacza brak podstaw do obliczenia. Wartości i kolejność przy remisach są zmienne. Nie wymagaj określonej liczby dysków ani progów zdrowia. FAIL: błąd CIM, nieprawidłowe liczniki lub brak sekcji.

## W razie błędu

Jeśli CIM zwraca błąd, sprawdź Windows i dostęp do klas osobno. Nie wyłączaj zabezpieczeń ani nie uruchamiaj automatycznie jako administrator. Przy brakującym liczniku zachowaj null, nie zastępuj go zerem. Nie pokazuj danych prywatnych jako przykładu publicznego. Zachowaj komunikat diagnostyczny bez prywatnych danych środowiska; nie oznaczaj niewykonanego testu jako PASS.
