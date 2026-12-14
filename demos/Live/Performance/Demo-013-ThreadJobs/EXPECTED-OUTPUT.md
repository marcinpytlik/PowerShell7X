# Demo 013 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Dwa wiersze: Start-Job oraz Start-ThreadJob. Pierwszy: WorkerPID różny od ParentPID, typowo Type=Deserialized.System.Diagnostics.Process. Drugi: WorkerPID równy ParentPID, typowo Type=System.Diagnostics.Process. Ms to czas w milisekundach, może być 0 przy bardzo krótkim pomiarze.

## Kryteria akceptacji i zmienność

PASS: dwa wiersze z oczekiwanymi nazwami poleceń, relacja PID zgodna z modelem, typy zgodne z mechanizmem serializacji, nieujemny Ms, brak nieobsłużonych błędów. Nie wymagaj stałych PID, czasów ani konkretnego stosunku szybkości. FAIL: niezgodność relacji PID/typu, brak wiersza lub błąd.

## W razie błędu

Jeśli polecenie Start-ThreadJob nie jest dostępne, pokaż wynik Demo 012 i omów kontrast bez deklarowania zaliczenia Demo 013. Nie instaluj modułu automatycznie. Jeśli pomiary nie wykazują oczekiwanej różnicy, omów narzut i powtórz jako osobną próbę; nie zmieniaj danych. Zachowaj komunikat diagnostyczny bez prywatnych danych środowiska; nie oznaczaj niewykonanego testu jako PASS.
