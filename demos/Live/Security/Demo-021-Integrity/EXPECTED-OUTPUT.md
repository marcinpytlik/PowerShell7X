# Demo 021 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Trzy obiekty w kolejności nazw: a.txt / Modified; b.txt / Removed; c.txt / Added. W podstawowym scenariuszu nie ma Unchanged. Katalog fixture jest usuwany w finally.

## Kryteria akceptacji i zmienność

PASS: dokładnie trzy powyższe pary Name/Status, brak nieobsłużonego błędu i brak nowego katalogu po zakończeniu. FAIL: błędna klasyfikacja lub pozostawione zasoby. Nie wymagaj konkretnych wartości hash, których raport nie zwraca.

## W razie błędu

Przy błędzie dostępu sprawdź wyłącznie katalog konkretnego uruchomienia. Nie uruchamiaj rekursywnego usuwania na innych ścieżkach. Nie zastępuj nieodczytanego pliku pustym hashem. Zachowaj wyłącznie bezpieczne informacje diagnostyczne; nie oznaczaj niewykonanego testu jako PASS.
