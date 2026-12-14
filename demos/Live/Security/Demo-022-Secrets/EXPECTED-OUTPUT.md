# Demo 022 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

RoundtripLengthMatches=True, RoundtripContentMatches=True, SameLengthDifferentContentRejected=True, Scope='Windows DPAPI current user'. Nie pojawia się plaintext ani zaszyfrowany blob. Katalog jest usuwany, a SecureString i BSTR zwalniane zgodnie z kodem.

## Kryteria akceptacji i zmienność

PASS: wszystkie trzy wartości True, prawidłowy Scope i brak nieobsłużonego błędu. Cleanup katalogu należy zweryfikować niezależnie; stan pamięci nie jest mierzony. FAIL: niezgodność treści, zaakceptowanie innej treści lub ujawnienie sekretu. Inna platforma jest poza zakresem.

## W razie błędu

Po błędzie nie drukuj plaintext ani blobu. Sprawdź Windows, profil użytkownika oraz zapis w katalogu tymczasowym. Nie zmieniaj tożsamości procesu ani nie eksportuj kluczy DPAPI w celu wymuszenia PASS. Zachowaj wyłącznie bezpieczne informacje diagnostyczne; nie oznaczaj niewykonanego testu jako PASS.
