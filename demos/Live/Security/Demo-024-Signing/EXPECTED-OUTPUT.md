# Demo 024 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Domyślnie UnsignedStatus=NotSigned, RuntimeStatus zależny od instalacji, OptionalSigning.Status=SKIP i pozostałe pola opcjonalne null. Opcjonalnie Status=PASS, SignedStatus=Valid z TrustEvidence=WindowsValid albo NotTrusted/UnknownError z TrustEvidence=UntrustedRootCorroborated po spełnieniu dodatkowych warunków; SignerMatches=True, SignatureBlockPresent=True, TamperedStatus=HashMismatch, HashChanged=True.

## Kryteria akceptacji i zmienność

PASS podstawowy: NotSigned i poprawny odczyt runtime, SKIP dla opcjonalnej ścieżki bez certyfikatu. PASS opcjonalny: wszystkie wymienione dowody, akceptowalna kombinacja statusu i TrustEvidence oraz HashMismatch po zmianie. SKIP nie oznacza PASS opcjonalnego testu. FAIL: niezgodny podpisujący, niedostateczne dowody łańcucha, inny status, brak HashMismatch lub błąd. Brak zmian magazynów i polityki wynika z kodu; niezależna kontrola wymaga porównania stanu przed/po.

## W razie błędu

Bez odpowiedniego certyfikatu pozostaw SKIP. Przy nieoczekiwanym statusie zachowaj komunikat diagnostyczny, nie akceptuj dowolnego UnknownError. Nie dodawaj certyfikatu do Root/TrustedPublisher i nie wyłączaj walidacji. Nie uruchamiaj podpisanej ani zmodyfikowanej fikstury. Certyfikat dostarczony przez instruktora nie jest usuwany przez demo; jego cykl życia jest odrębnym zadaniem. Zachowaj wyłącznie bezpieczne informacje diagnostyczne; nie oznaczaj niewykonanego testu jako PASS.
