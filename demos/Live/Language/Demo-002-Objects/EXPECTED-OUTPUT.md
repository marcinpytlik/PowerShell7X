# Demo 002 — Oczekiwane wyniki

Baseline kodu: b1255f94. Poniżej kontrakt i przykładowa interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Get-Member pokazuje członków System.Diagnostics.Process, projekcja obejmuje Name, Id, WorkingSet64, a końcowy typ to System.Diagnostics.Process. Id odpowiada PID procesu wykonującego demo.

## Kryteria akceptacji i zmienność

Nazwy, PID, pamięć i lista członków zależą od platformy/runtime. PASS: wszystkie trzy etapy wykonane; FAIL: brak procesu, błąd lub niezgodny typ.

## W razie błędu

Jeżeli konsola miesza formatowanie, wykonaj osobno polecenia z sekcji live. Nie kończ pipeline Format-Table przed dalszym filtrowaniem. Zachowaj komunikat błędu bez prywatnych danych środowiska i nie oznaczaj niewykonanego testu jako PASS.
