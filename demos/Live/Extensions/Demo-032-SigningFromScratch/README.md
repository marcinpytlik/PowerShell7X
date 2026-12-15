# Demo 032 — Podpisywanie skryptu od podstaw

Czas: 7 minut. Windows, PowerShell 7.6, New-SelfSignedCertificate i Authenticode. Rozszerzenie Demo 024, nie nowa implementacja walidacji.

## Prowadzenie
- 0–1 min: różnica między podpisem a zaufaniem do wydawcy.
- 1–2 min: pokaż New-SelfSignedCertificate -Type CodeSigningCert, RSA 2048, SHA256, CurrentUser/My, klucz nieeksportowalny i EKU Code Signing.
- 2–3 min: pokaż plik sample.ps1 i Get-AuthenticodeSignature (NotSigned) w kodzie Demo 024.
- 3–5 min: Set-AuthenticodeSignature, ponowna kontrola podpisu, zmiana Write-Output 42 na 43 bez wykonywania pliku.
- 5–6 min: omów SignerMatches, SignatureBlockPresent, TrustEvidence i HashMismatch.
- 6–7 min: usuń własny certyfikat, omów produkcyjne CA, ochronę klucza i timestamp.

```powershell
./demos/Live/Extensions/Demo-032-SigningFromScratch/Demo.ps1 -ApproveLabSigning
```

Dodatkowy skrypt tworzy jednorazowy certyfikat LAB i przekazuje go do zaakceptowanego runnera Demo 024. Nie modyfikuje prawdziwych skryptów, nie uruchamia podpisanej fikstury i nie importuje certyfikatu do Root ani TrustedPublisher. W finally usuwa certyfikat i jego klucz przez dokładny thumbprint. Nie zmienia ExecutionPolicy.

Oczekuj OptionalSigning.Status=PASS, SignerMatches=True, SignatureBlockPresent=True, TamperedStatus=HashMismatch. UnknownError jest dopuszczalny tylko z UntrustedRootCorroborated i pozostałymi warunkami Demo 024; nie oznacza zaufanego podpisu. Brak certyfikatu produkcyjnego jest celowy. Nie wyłączaj walidacji ani nie dodawaj certyfikatu do zaufanych magazynów dla wymuszenia Valid. Jeśli rozszerzenie zawiedzie, uruchom zwykłe Demo 024 i omów kontrakt wyniku. Nie używaj klucza produkcyjnego.
