# Demo 024 — Signing

Czas: 7 min. LD-03D: oczekuje na lokalną walidację.

```powershell
./Demo.ps1
$r = ./Demo.ps1 -PassThru
```

Domyślnie tylko odczyt podpisu pliku pwsh.exe i fikcyjnego skryptu. Oczekiwane NotSigned dla fikstury; status runtime zależy od instalacji i zaufania. OptionalSigning.Status = SKIP.

Opcjonalny test wymaga osobnego, jawnie wybranego certyfikatu LAB do podpisywania kodu z kluczem prywatnym i EKU Code Signing. Przekaż obiekt certyfikatu jako -LabCertificate w tej samej sesji. Nie używaj certyfikatu produkcyjnego ani klucza organizacji. Demo nie generuje certyfikatu, nie importuje go do magazynu i nie zmienia zaufania ani ExecutionPolicy.

Podpisujemy wyłącznie nową fiksturę w unikalnym katalogu tymczasowym, nie uruchamiamy jej, odczytujemy status, modyfikujemy treść i oczekujemy HashMismatch oraz zmiany SHA256. Początkowy status Valid oznacza pozytywny wynik weryfikacji Windows. NotTrusted lub UnknownError może zostać zaakceptowany wyłącznie jako kontrolowany scenariusz niezaufanego LAB, jeśli niezależna diagnostyka X509Chain potwierdzi pojedynczy certyfikat self-issued oraz wyłącznie flagę UntrustedRoot, podpis Authenticode jest obecny, podpisujący zgodny, a status podpisania i odczytu zgodny. TrustEvidence = UntrustedRootCorroborated nie oznacza zaufania ani ustalenia dokładnego natywnego HRESULT Authenticode. Diagnostyka łańcucha nie sprawdza odwołania i nie pobiera certyfikatów. Nadal wymagamy HashMismatch po modyfikacji i zmiany SHA256. Inne statusy lub flagi wymagają diagnostyki; nie obchodzimy walidacji. Katalog jest usuwany w finally. Opcjonalny scenariusz bez odpowiedniego certyfikatu pozostaje SKIP, a nie PASS.
