# LD-03G.3B — Authenticode & Interactive Preview

Opcjonalne tryby są rozłączne z grupami, SQL i listowaniem. Bez jawnego wyboru standardowe demo 024 nie podpisuje, demo 027 nie otwiera przeglądarki. Nie zmieniamy skryptów demo.

## Authenticode

```powershell
# Obiekt dedykowanego certyfikatu testowego, utworzonego wcześniej przez instruktora.
$r = ./demos/Live/Invoke-Demo.ps1 -Id '024' -LabCertificate $LabCertificate -ApproveLabSigning -PassThru
$r.Results[0].Signing.OptionalSigning
```

Wymagany Windows, jawna zgoda, certyfikat self-issued (Subject=Issuer), prywatny klucz, aktualna ważność oraz jawny EKU Code Signing 1.3.6.1.5.5.7.3.3. Self-issued nie oznacza kryptograficznie potwierdzonego self-signed ani certyfikatu LAB; instruktor odpowiada za wybór dedykowanego klucza. Runner nie tworzy, nie eksportuje, nie usuwa i nie ufa automatycznie certyfikatowi. Nie używaj klucza produkcyjnego. Obiekt przekazywany w bieżącym procesie. Demo podpisuje wyłącznie własny tymczasowy sample.ps1, następnie modyfikuje treść i usuwa fixture. Runner wymaga NotSigned przed podpisem, zgodności podpisującego, bloku podpisu, HashMismatch i zmiany hasha. Valid/WindowsValid lub NotTrusted/UnknownError z UntrustedRootCorroborated są rozróżniane. Niezaufany test nie dowodzi pełnej walidacji kryptograficznej lub revocation ani dokładnego HRESULT. Nie zmieniamy execution policy ani zaufania.

## HTML Preview

```powershell
$r = ./demos/Live/Invoke-Demo.ps1 -Id '027' -Preview -PassThru
$r.Results
```

Wymaga jawnego Preview, Id 027, preflight READY, UserInteractive oraz nieprzekierowanego wejścia konsoli. Są to heurystyki, nie dowód GUI. Runner wywołuje demo w bieżącym procesie z Preview, bez przekazania PassThru do demo. Przeglądarka lub domyślna aplikacja HTML otwiera lokalny raport; obejrzyj go, zamknij podgląd i naciśnij Enter w konsoli. Raport jest usuwany przez demo. Nie ma automatycznego timeoutu ani potwierdzenia renderowania. PASS oznacza zakończenie bez wyjątku, nie niezależny dowód podglądu. Instruktor potwierdza wizualnie i sprawdza cleanup.

## Kontrakt raportu

ExecutionMode=InProcess dla obu jawnych trybów, ExitCode=null; DurationMs obejmuje oczekiwanie na Enter przy Preview. Signing zawiera wynik wyłącznie zaakceptowanego jawnego podpisywania. PreviewRequested oznacza żądanie, nie dowód otwarcia. SKIP przy niegotowym środowisku ma ExecutionMode=None. FAIL zawiera ogólny Reason i ErrorType, bez surowych komunikatów. Niepoprawne parametry są odrzucane przed wykonaniem. PassThru na runnerze zwraca raport, ale nie wyłącza interakcji. Standardowe grupy i pojedyncze wywołania bez nowych parametrów zachowują ChildProcess.

## Akceptacja

Sprawdź: zwykłe 024/027, jawne podpisanie dedykowanym certyfikatem, odrzucenie niewłaściwego Id i fałszywej zgody, brak klucza prywatnego, nieprawidłowy EKU, jawny podgląd z ręcznym potwierdzeniem, niezmienność magazynów certyfikatów i execution policy po usunięciu własnego certyfikatu testowego przez instruktora, cleanup temp i jobów. Dodatkowe testy negatywne oraz regresja w LD-03G.3C/4. Brak GUI oznacza NOT_TESTED dla podglądu. Nie wykonuj na produkcji.
