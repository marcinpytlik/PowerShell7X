# Demo 022 — Secrets

Czas: 7 min. LD-03D: oczekuje na lokalną walidację.

```powershell
./Demo.ps1
$r = ./Demo.ps1 -PassThru
```

Porównujemy pełną zawartość fikcyjnego sekretu po DPAPI roundtrip, a następnie odrzucamy inny sekret tej samej długości. Oczekujemy trzech wartości True. Nie wyświetlamy tekstu jawnego ani zaszyfrowanego blobu. Windows jest wymagany.

Omów powiązanie DPAPI z kontekstem użytkownika i maszyny, różnicę między długością i zawartością, oraz cleanup. BSTR chwilowo zawiera jawne dane w pamięci niezarządzanej; ZeroFreeBSTR zeruje i zwalnia bufor, SecureString jest zwalniany w finally. Fikcyjne literały w kodzie nie są wzorcem przechowywania prawdziwych haseł. Nie gwarantujemy stałoczasowości ani ochrony przed procesem z dostępem do pamięci. Plik tymczasowy jest usuwany, nie jest to gwarancja bezpiecznego wymazania nośnika.
