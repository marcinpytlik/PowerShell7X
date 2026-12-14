# Demo 024 — Signing

Czas: 7 min. LD-03D: oczekuje na lokalną walidację.

```powershell
./Demo.ps1
$r = ./Demo.ps1 -PassThru
```

Domyślnie tylko odczyt podpisu pliku pwsh.exe i fikcyjnego skryptu. Oczekiwane NotSigned dla fikstury; status runtime zależy od instalacji i zaufania. OptionalSigning.Status = SKIP.

Opcjonalny test wymaga osobnego, jawnie wybranego certyfikatu LAB do podpisywania kodu z kluczem prywatnym i EKU Code Signing. Przekaż obiekt certyfikatu jako -LabCertificate w tej samej sesji. Nie używaj certyfikatu produkcyjnego ani klucza organizacji. Demo nie generuje certyfikatu, nie importuje go do magazynu i nie zmienia zaufania ani ExecutionPolicy.

Podpisujemy wyłącznie nową fiksturę w unikalnym katalogu tymczasowym, nie uruchamiamy jej, odczytujemy status, modyfikujemy treść i oczekujemy HashMismatch oraz zmiany SHA256. Początkowy status Valid lub NotTrusted jest akceptowany; NotTrusted nie oznacza zaufanego podpisu. Inne statusy wymagają diagnostyki środowiska; nie obchodzimy walidacji. Katalog jest usuwany w finally. Opcjonalny scenariusz bez odpowiedniego certyfikatu pozostaje SKIP, a nie PASS.
