# Demo 009 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Komunikat WhatIf dla sample.txt; pierwszy Test-Path: True; drugi Test-Path po faktycznym usunięciu: False. Katalog tymczasowy jest usuwany w finally.

## Kryteria akceptacji i zmienność

PASS: True po symulacji, False po usunięciu, brak nowego katalogu SQLManiak-Demo-* po zakończeniu. Komunikat WhatIf i ścieżka zależą od języka oraz sesji. FAIL: plik znika w symulacji, istnieje po właściwej operacji lub pozostały zasoby.

## W razie błędu

Nie powtarzaj usuwania na ręcznie wybranej ścieżce. W razie błędu sprawdź tylko unikalny katalog utworzony przez demo. Nie wyłączaj globalnie ConfirmPreference. Upewnij się, że nie pozostał katalog testowy. Zachowaj komunikat diagnostyczny bez prywatnych danych środowiska; nie oznaczaj niewykonanego testu jako PASS.
