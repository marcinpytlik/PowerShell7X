# Demo 018 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Cztery rekordy symulacji: LabWeb / Running / True / None; LabWorker / Stopped / True / Would restart; LabOptional / Stopped / False / None; LabStarting / StartPending / True / Wait and recheck. ChangesPerformed=0. Na Windows do pięciu odczytanych usług, poza Windows zero; wartości rzeczywiste nie są ustalone.

## Kryteria akceptacji i zmienność

PASS: cztery dokładne decyzje zgodne z fixtures i ChangesPerformed=0, brak nieobsłużonego błędu. Nie wymagaj konkretnych nazw usług rzeczywistych. Raport nie jest dowodem niezależnego audytu zmian. FAIL: inna decyzja, błąd odczytu lub jakakolwiek operacja modyfikująca usługę.

## W razie błędu

Jeżeli Get-Service nie działa, nie eskaluj uprawnień automatycznie. Pokaż cztery fikcyjne przypadki z dokumentu, oznaczając odczyt rzeczywistych usług jako niewykonany. Nie zastępuj tekstu Would restart poleceniem restartującym usługę. Zachowaj komunikat diagnostyczny bez prywatnych danych środowiska; nie oznaczaj niewykonanego testu jako PASS.
