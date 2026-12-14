# Demo 020 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

WhatIf wskazuje old.log. Po właściwym usunięciu Get-ChildItem zwraca jeden obiekt FileInfo o Name=new.log; finally usuwa katalog wraz z new.log. Dodatkowy test zwraca 0 nowych katalogów, przy braku równoległego tworzenia innych fixtures. Ścieżki i daty są zmienne.

## Kryteria akceptacji i zmienność

PASS: symulacja wskazuje wyłącznie old.log, po usunięciu wynik zawiera wyłącznie new.log, cleanup nie pozostawia nowego katalogu. Podstawowy skrypt nie wykonuje osobnej asercji stanu po WhatIf; instruktor interpretuje komunikat i końcowy wynik. FAIL: zły wybór, brak new.log przed cleanup, nieobsłużony błąd lub pozostawiony katalog.

## W razie błędu

Przy niepowodzeniu nie wykonuj ręcznego rekursywnego usuwania szerokiej ścieżki. Sprawdź wyłącznie katalog konkretnego uruchomienia. Nie usuwaj innych katalogów SQLManiak-Demo-* ani prawdziwych logów. Jeśli porównanie zasobów wskazuje nowy katalog, wyjaśnij jego pochodzenie przed cleanup. Zachowaj komunikat diagnostyczny bez prywatnych danych środowiska; nie oznaczaj niewykonanego testu jako PASS.
