# Demo 022 — Secrets — Windows DPAPI i weryfikacja roundtrip

Czas: 7 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik rozumie zakres DPAPI, odróżnia zgodność długości od zgodności treści i zna ograniczenia SecureString oraz pamięci procesu.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. Windows i lokalny kontekst użytkownika. Używamy wyłącznie fikcyjnych literałów dostarczonych w kodzie; nie podawaj haseł produkcyjnych ani nie pokazuj zaszyfrowanego blobu.

## Harmonogram

- 0–1 min — zapytaj, czy zakodowanie sekretu to jego ochrona.
- 1–2 min — pokaż SecureString oraz ConvertFrom-SecureString bez klucza na Windows.
- 2–3 min — omów odczyt i ConvertTo-SecureString.
- 3–5 min — uruchom skrypt, pokaż trzy wartości True i Scope.
- 5–6 min — wyjaśnij porównanie jednostek UTF-16 i cleanup BSTR.
- 6–7 min — omów granice DPAPI oraz bezpieczne zarządzanie sekretami.

## Polecenia na żywo

```powershell
./Demo.ps1
$r = ./Demo.ps1 -PassThru
$r | Format-List
if (-not ($r.RoundtripLengthMatches -and $r.RoundtripContentMatches -and $r.SameLengthDifferentContentRejected)) {
    throw 'DPAPI demo verification failed'
}
```

Polecenia uzupełniające służą interpretacji i dodatkowej kontroli instruktorskiej.

## Omówienie kodu

Na Windows ConvertFrom-SecureString bez Key/SecureKey używa DPAPI w kontekście bieżącego użytkownika; możliwość odtworzenia zależy od kontekstu i dostępności kluczy DPAPI, zwykle związanych z profilem i maszyną. Nie traktuj pliku jako przenośnego magazynu sekretów. Demo zapisuje zaszyfrowaną reprezentację i odtwarza SecureString. Test-LabSecureStringEqual porównuje długości, następnie wszystkie jednostki UTF-16 za pomocą XOR/OR. BSTR chwilowo zawiera jawne dane w pamięci niezarządzanej; ZeroFreeBSTR zeruje i zwalnia bufory. Nie tworzymy w tej funkcji zarządzanego plaintext string podczas porównania, ale fikcyjne literały wejściowe występują jawnie w kodzie. SecureString są zwalniane w finally. Nie gwarantujemy stałoczasowości, ochrony przed odczytem pamięci ani bezpiecznego wymazania nośnika.

## Pytania i odpowiedzi

**Czy Base64 daje taką ochronę jak DPAPI?** Nie.

**Czy identyczna długość wystarcza do weryfikacji?** Nie; przykład odrzuca inną treść tej samej długości.

**Czy SecureString chroni przed administratorem z dostępem do pamięci procesu?** Nie jest taką gwarancją.

**Czy skopiowany plik zawsze odszyfruje się na innym koncie?** Nie; zależy od kluczy i kontekstu DPAPI.

## Pułapki i plan awaryjny

Po błędzie nie drukuj plaintext ani blobu. Sprawdź Windows, profil użytkownika oraz zapis w katalogu tymczasowym. Nie zmieniaj tożsamości procesu ani nie eksportuj kluczy DPAPI w celu wymuszenia PASS. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Omówienie sekretów lokalnych skryptów administracyjnych; dla produkcji wybierz zarządzany vault lub odpowiednią tożsamość usługi i politykę dostępu. Demo nie implementuje rotacji, audytu ani współdzielenia sekretów.
