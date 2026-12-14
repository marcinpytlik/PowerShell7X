# Demo 012 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Jeden obiekt z Result=42 i PID procesu potomnego różnym od $PID procesu wykonującego skrypt. Mogą pojawić się metadane joba. Dodatkowa kontrola w INSTRUCTOR.md zwraca True dla różnicy PID oraz 0 nowych jobów po wykonaniu.

## Kryteria akceptacji i zmienność

PASS: Result=42, PID dodatni i odmienny od PID hosta, brak nowego joba po zakończeniu; bez nieobsłużonych błędów. PID i metadane zależą od wykonania. Kontrola cleanup porównuje identyfikatory sprzed i po, zakładając brak równoległego tworzenia obcych jobów. FAIL: brak wyniku, ten sam PID lub pozostawiony job.

## W razie błędu

Jeżeli Start-Job nie działa, sprawdź wersję PowerShell i możliwość tworzenia procesów. Nie uruchamiaj Remove-Job *; zachowaj cudze joby. W razie zawieszenia przerwij własną demonstrację i sprawdź jej zasoby. Nie twierdź, że skrypt ma wbudowany timeout. Zachowaj komunikat diagnostyczny bez prywatnych danych środowiska; nie oznaczaj niewykonanego testu jako PASS.
