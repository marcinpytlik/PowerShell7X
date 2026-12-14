# Demo 024 — Authenticode — podpis, zaufanie i modyfikacja

Czas: 7 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik rozróżnia obecność podpisu, wynik weryfikacji Windows, diagnostykę niezaufanego łańcucha oraz wykrycie zmiany podpisanej treści.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. Windows, PowerShell 7.6.x. Domyślny scenariusz działa bez certyfikatu. Opcjonalny scenariusz wymaga wcześniej przygotowanego i jawnie wybranego obiektu X509Certificate2 LAB z kluczem prywatnym, aktualnym okresem ważności i jawnym EKU Code Signing (OID 1.3.6.1.5.5.7.3.3). Nie używaj klucza produkcyjnego. Nie generuj ani nie importuj certyfikatu w trakcie tej demonstracji.

## Harmonogram

- 0–1 min — zapytaj, czy obecność podpisu oznacza zaufanie.
- 1–2 min — uruchom domyślny odczyt unsigned i pwsh.exe.
- 2–3 min — omów wymagania certyfikatu i znaczenie SKIP.
- 3–5 min — jeśli dostępny jest certyfikat LAB, wykonaj opcjonalny test; w przeciwnym razie pokaż kontrakt wyników.
- 5–6 min — omów WindowsValid, UntrustedRootCorroborated i HashMismatch.
- 6–7 min — podsumuj ograniczenia łańcucha, odwołania i ExecutionPolicy.

## Polecenia na żywo

```powershell
./Demo.ps1
$r = ./Demo.ps1 -PassThru
$r.OptionalSigning
# Opcjonalnie: wyłącznie wcześniej jawnie wybrany obiekt certyfikatu LAB.
# $r = ./Demo.ps1 -LabCertificate $LabCertificate -PassThru
# $r.OptionalSigning | Format-List
```

Polecenia uzupełniające służą interpretacji i dodatkowej kontroli instruktorskiej.

## Omówienie kodu

Domyślna ścieżka tworzy sample.ps1, sprawdza jego NotSigned oraz odczytuje status podpisu pwsh.exe; status runtime nie jest asercją. OptionalSigning.Status pozostaje SKIP. Opcjonalna ścieżka sprawdza klucz prywatny, daty i jawne EKU, podpisuje wyłącznie fixture przez Set-AuthenticodeSignature SHA256 i nie wykonuje podpisanego kodu. Weryfikuje zgodność thumbprint podpisującego, obecność obu znaczników bloku podpisu, SignatureType=Authenticode oraz zgodność statusu podpisania i odczytu. Valid daje WindowsValid. NotTrusted/UnknownError dopuszczalne są tylko gdy certyfikat jest self-issued (Subject=Issuer), a niezależny X509Chain nie przechodzi Build i wykazuje dokładnie jedną flagę UntrustedRoot, dokładnie jeden element zgodny z certyfikatem LAB. ChainPolicy wyłącza sprawdzanie odwołania i pobieranie certyfikatów, dodaje politykę Code Signing. To diagnostyka pomocnicza, nie dowód natywnego HRESULT, zaufania ani pełnej poprawności kryptograficznej podpisu. Następnie skrypt zmienia Write-Output 42 na 43 zachowując blok podpisu i wymaga HashMismatch oraz różnego SHA256 całego pliku. finally usuwa fixture i zwalnia obiekt łańcucha. Nie zmienia trust store ani ExecutionPolicy.

## Pytania i odpowiedzi

**Czy UnknownError sam w sobie oznacza niezaufany root?** Nie; wymagana jest dodatkowa kontrola łańcucha i pozostałe dowody.

**Czy UntrustedRootCorroborated oznacza zaufany podpis?** Nie.

**Czy HashMismatch po zmianie oznacza, że podpis przed zmianą był zaufany?** Nie; wykazuje wykrytą niezgodność podpisanej treści.

**Czy ExecutionPolicy jest granicą bezpieczeństwa?** Nie; nie zmieniamy jej w demo.

## Pułapki i plan awaryjny

Bez odpowiedniego certyfikatu pozostaw SKIP. Przy nieoczekiwanym statusie zachowaj komunikat diagnostyczny, nie akceptuj dowolnego UnknownError. Nie dodawaj certyfikatu do Root/TrustedPublisher i nie wyłączaj walidacji. Nie uruchamiaj podpisanej ani zmodyfikowanej fikstury. Certyfikat dostarczony przez instruktora nie jest usuwany przez demo; jego cykl życia jest odrębnym zadaniem. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Weryfikacja podpisów skryptów administracyjnych i kontrola artefaktów przed wdrożeniem. Produkcyjnie używaj zatwierdzonego procesu podpisywania, ochrony klucza, walidacji zaufania i odwołania.
