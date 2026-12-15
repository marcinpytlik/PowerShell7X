# Laboratorium szkoleniowe — audyt SPN (45 min)

**Cel:** przeprowadzić audyt bez dostępu do AD, odróżnić obserwację od decyzji i sporządzić pakiet dla administratora AD. Wymaga PowerShell 7.6+, żadnych haseł, RSAT ani połączeń z siecią. Wszystkie hosty i konta fikcyjne; adresy z zakresu dokumentacyjnego. Nie uruchamiaj prób live z fixture.

## Przebieg

| Czas | Zadanie |
|---:|---|
| 5 min | Identyfikacja dwóch hopów oraz różnicy między zapisanymi poświadczeniami Windows a delegacją użytkownika. |
| 10 min | Odczyt fixture, parser SPN, delegacja i lokalny konflikt własności. |
| 10 min | Korelacja DNS/TCP/AD, ręczna recenzja, decyzje KEEP/INVESTIGATE/REMOVE-CANDIDATE. |
| 10 min | Eksport raportu i pakietu, porównanie snapshotów po symulacji. |
| 10 min | Omówienie rozdziału obowiązków, ograniczeń i scenariusza live. |

Z repozytorium wykonaj (nowy katalog lokalny poza repo; dostosuj do polityki ACL):

```powershell
$out = Join-Path ([System.IO.Path]::GetTempPath()) ('sqlmaniak-spn-training-' + [guid]::NewGuid().ToString('N'))
[void] [System.IO.Directory]::CreateDirectory($out)
$demo = ./toolkit/SQLManiak.SPN.Audit/Demos/Invoke-SpnAuditDemo.ps1 -OutputDirectory $out
$demo.Classification | Format-Table RawSpn,Decision,ReasonCode
$demo.Delegation | Format-Table SamAccountName,TrustedForDelegation,KcdStatus,RbcdTargetStatus
$demo.DuplicateSummary
$demo.Packet | Select-Object CandidateCount,BlockedCount,ApprovalStatus
$demo.SimulatedDelta.Results | Format-List
$demo.Artifacts | Format-Table Path,SHA256
```

Katalog ma być pusty; skrypt nie nadpisuje artefaktów. Otwórz lokalny HTML, a CSV importuj jako tekst. Data oceny jest stała dla powtarzalnego szkolenia. Snapshot `training-simulated-after.json` powstaje ze zmienionych danych syntetycznych w pamięci, nie z AD.

## Oczekiwane cele weryfikacji

- 2 konta, 7 obserwowanych wartości SPN; konflikt własności dla jednej wartości (w obrębie przekazanego zakresu).
- 2 KEEP, 4 INVESTIGATE, 1 REMOVE-CANDIDATE. Kandydat to rekomendacja, nie zgoda.
- 6 nowych plików z SHA256: raport HTML/CSV/JSON, snapshot przed, pakiet oraz snapshot po symulacji.
- Symulowana różnica: jedna wartość przestała być obserwowana dla tego samego GUID; brak dowodu rzeczywistej zmiany w katalogu.
- Brak operacji sieciowych i modyfikacji AD.

## Pytania do samodzielnej pracy

1. Czy nieudany DNS sam w sobie świadczy o wycofaniu usługi?
2. Czy SPN zgłaszany dla nazwy wirtualnej FCI powinien być badany tak jak nazwa fizycznego węzła?
3. Dlaczego identyczny SPN na dwóch różnych GUID-ach nie oznacza jeszcze duplikatu w całym lesie zweryfikowanego przez moduł?
4. Dlaczego wynik auth_scheme=KERBEROS na sesji SQL nie dowodzi delegacji użytkownika przeglądarki?
5. Jak odróżnisz brak atrybutu od braku prawa odczytu?
6. Jakie dowody i akceptacje są wymagane przed przekazaniem rekomendacji administratorowi AD?

Po zakończeniu usuń wyłącznie utworzony katalog szkoleniowy zgodnie z polityką środowiska. Zobacz [runbook DBA](PBIRS-RUNBOOK.md). Rzeczywista integracja AD jest osobną bramką opisaną w [SPN-06](SPN-06-ACCEPTANCE.md).
