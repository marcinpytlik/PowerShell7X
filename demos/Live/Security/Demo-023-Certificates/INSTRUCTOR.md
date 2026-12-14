# Demo 023 — Certificate Store — ważność i monitorowanie

Czas: 6 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik interpretuje NotBefore/NotAfter, cztery klasy ważności i odróżnia ValidByDate od zaufania kryptograficznego.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. Windows Certificate Provider, odczyt CurrentUser/My i LocalMachine/Root. Domyślnie bez IncludeIdentity; nie pokazuj publicznie Subject, Thumbprint ani innych danych identyfikujących.

## Harmonogram

- 0–1 min — zapytaj, czy certyfikat w okresie ważności jest automatycznie zaufany.
- 1–2 min — omów dwa magazyny i wspólny punkt CheckedAt.
- 2–4 min — uruchom demo z WarningDays=30; pokaż podsumowania i cztery fixtures.
- 4–5 min — pokaż PassThru i interpretację progu.
- 5–6 min — omów łańcuch, EKU i odwołanie jako osobne kontrole.

## Polecenia na żywo

```powershell
./Demo.ps1 -WarningDays 30
$r = ./Demo.ps1 -WarningDays 30 -PassThru
$r.Stores | Select-Object Store,Count
$r.FixtureChecks | Format-Table -AutoSize
$r.Stores | ForEach-Object {
    $_.Certificates | Where-Object Status -eq 'ExpiringSoon'
}
```

Polecenia uzupełniające służą interpretacji i dodatkowej kontroli instruktorskiej.

## Omówienie kodu

Get-LabValidity stosuje warunki kolejno: NotAfter <= Now daje Expired; NotBefore > Now daje NotYetValid; NotAfter <= Now.AddDays(WarningDays) daje ExpiringSoon; pozostałe ValidByDate. DaysLeft to Floor różnicy w dniach, więc mniej niż doba może dać 0 mimo jeszcze ważnego certyfikatu. WarningDays ma zakres 1–365. Wszystkie rekordy korzystają z jednego Now. Dwa magazyny są raportowane osobno, a konsola ogranicza szczegóły do pierwszych 10 pozycji posortowanych według NotAfter; PassThru zawiera wszystkie odczytane rekordy. Cztery fikstury sprawdzają rzadkie stany bez modyfikowania magazynów. IncludeIdentity rozszerza raport lokalny o Subject i Thumbprint, nie jest potrzebne w publicznym demo.

## Pytania i odpowiedzi

**Czy ValidByDate oznacza Valid w Authenticode?** Nie; to tylko klasyfikacja dat.

**Czy Expired w magazynie Root oznacza, że należy usunąć certyfikat?** Nie, nie podejmuj takiej decyzji bez analizy łańcuchów i polityki systemu.

**Czy DaysLeft=0 zawsze oznacza Expired?** Nie, Floor może dać 0 przy dodatniej różnicy krótszej niż doba.

**Czy monitorowanie obejmuje wszystkie magazyny?** Nie, tylko dwa jawnie wskazane.

## Pułapki i plan awaryjny

Przy błędzie providera nie zmieniaj ACL i nie importuj certyfikatów. Jeżeli nie ma certyfikatów w konkretnej klasie, pokaż deterministyczne fixtures. Nie wymuszaj identyfikacji na publicznym ekranie. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Monitoring terminów odnowienia certyfikatów Windows i planowanie rotacji. Dla SQL Server lub usług WWW dodaj odrębne kontrole certyfikatu przypisanego do usługi, nazwy, EKU, zaufania i odwołania.
