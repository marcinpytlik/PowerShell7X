# Phase 02B — Sylabus modułów

Projekt, nie gotowe materiały. Każda lekcja ma nadrzędny cel 02A, szczegółowy wynik, proponowany dowód i kandydatów poleceń. Wszystkie NOT_TESTED. T/D/P = teoria/demo/praktyka w minutach; praktyka obejmuje sprawdzenie wyniku i cleanup. Polecenia Windows w modułach CORE są wariantami, nie wymaganiem przenośnej ścieżki. Polecenia cloud w standardzie to odniesienia offline, nie logowanie. Szczegółowa akceptacja ćwiczeń w 02C/02D.

## M01 — Fundamenty PowerShell (140 min)

Cel nadrzędny: M01-LO01; źródła: 01; zależności: —.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M01-L01 Host i pomoc | Rozpoznaje host i składnię | 20/20/20 | Get-Host (LOCAL_FIXTURE_CANDIDATE), Get-Command (LOCAL_FIXTURE_CANDIDATE), Get-Help (LOCAL_FIXTURE_CANDIDATE) |
| M01-L02 Obiekty i diagnostyka | Odczytuje typy i właściwości oraz filtruje wynik | 20/20/40 | Get-Member (LOCAL_FIXTURE_CANDIDATE), Get-Process (LOCAL_FIXTURE_CANDIDATE), Get-WinEvent (WINDOWS_LAB_CANDIDATE) |

## M02 — Administracja lokalna i katalogowa (180 min)

Cel nadrzędny: M02-LO01; źródła: 02; zależności: M01.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M02-L01 System i sieć | Porównuje konfigurację sieci i stan usług | 30/25/25 | Get-NetIPConfiguration (WINDOWS_LAB_CANDIDATE), Get-DnsClientServerAddress (WINDOWS_LAB_CANDIDATE), Get-Service (WINDOWS_LAB_CANDIDATE) |
| M02-L02 AD i IIS | Projektuje ograniczoną zmianę OU lub IIS i rollback | 25/25/50 | Get-ADUser (WINDOWS_LAB_CANDIDATE), Get-ADComputer (WINDOWS_LAB_CANDIDATE), Get-WindowsFeature (WINDOWS_LAB_CANDIDATE) |

## M03 — Potok i przetwarzanie obiektów (240 min)

Cel nadrzędny: M03-LO01; źródła: 03A, 03B; zależności: M01.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M03-L01 Potok i filtrowanie | Rozróżnia filtrację projekcję i formatowanie | 35/30/35 | Where-Object (LOCAL_FIXTURE_CANDIDATE), Select-Object (LOCAL_FIXTURE_CANDIDATE), Sort-Object (LOCAL_FIXTURE_CANDIDATE), Group-Object (LOCAL_FIXTURE_CANDIDATE) |
| M03-L02 Raporty i administracja | Eksportuje obiekty i projektuje bezpieczne filtry Windows | 35/30/75 | Export-Csv (LOCAL_FIXTURE_CANDIDATE), ConvertTo-Json (LOCAL_FIXTURE_CANDIDATE), Get-DhcpServerv4Scope (WINDOWS_LAB_CANDIDATE), Get-NetFirewallRule (WINDOWS_LAB_CANDIDATE) |

## M04 — Providery i PSDrive (120 min)

Cel nadrzędny: M04-LO01; źródła: 04; zależności: M01, M03.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M04-L01 Providery i ścieżki | Rozpoznaje providery i buduje ścieżki | 20/20/20 | Get-PSProvider (LOCAL_FIXTURE_CANDIDATE), Get-PSDrive (LOCAL_FIXTURE_CANDIDATE), Join-Path (LOCAL_FIXTURE_CANDIDATE), Test-Path (LOCAL_FIXTURE_CANDIDATE) |
| M04-L02 Izolowane operacje | Tworzy i usuwa własny PSDrive oraz rozpoznaje zakres SMB | 15/15/30 | New-PSDrive (LOCAL_FIXTURE_CANDIDATE), Remove-PSDrive (LOCAL_FIXTURE_CANDIDATE), Get-SmbShare (WINDOWS_LAB_CANDIDATE) |

## M05 — CIM i migracja WMI (150 min)

Cel nadrzędny: M05-LO01; źródła: 05; zależności: M01, M03.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M05-L01 CIM i WMI | Migruje odczyt WMI do CIM i rozpoznaje klasy | 25/25/20 | Get-CimInstance (WINDOWS_LAB_CANDIDATE), Get-CimClass (WINDOWS_LAB_CANDIDATE) |
| M05-L02 Sesje i metody | Analizuje wyniki metod i granice sesji | 25/20/35 | New-CimSession (WINDOWS_LAB_CANDIDATE), Remove-CimSession (WINDOWS_LAB_CANDIDATE), Invoke-CimMethod (DESIGN_ONLY) |

## M06 — Zmienne, typy i kolekcje (150 min)

Cel nadrzędny: M06-LO01; źródła: 06; zależności: M03.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M06-L01 Typy i kolekcje | Rozróżnia typy tablice słowniki i listy | 25/20/20 | Get-Member (LOCAL_FIXTURE_CANDIDATE), Measure-Object (LOCAL_FIXTURE_CANDIDATE) |
| M06-L02 Dane użytkowników | Waliduje i przetwarza syntetyczne rekordy | 20/15/50 | Import-Csv (LOCAL_FIXTURE_CANDIDATE), ForEach-Object (LOCAL_FIXTURE_CANDIDATE), Get-ADUser (WINDOWS_LAB_CANDIDATE) |

## M07 — Skrypty i automatyzacja (250 min)

Cel nadrzędny: M07-LO01; źródła: 07; zależności: M04, M06.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M07-L01 Skrypty i parametry | Tworzy skrypt parametryzowany z walidacją | 25/25/35 | Get-Content (LOCAL_FIXTURE_CANDIDATE), Import-Csv (LOCAL_FIXTURE_CANDIDATE), Write-Error (LOCAL_FIXTURE_CANDIDATE) |
| M07-L02 Bezpieczne zmiany | Projektuje dry-run obsługę błędów i podpisywanie | 25/20/35 | Get-AuthenticodeSignature (WINDOWS_LAB_CANDIDATE), Get-ExecutionPolicy (WINDOWS_LAB_CANDIDATE), Set-AuthenticodeSignature (DESIGN_ONLY) |
| M07-L03 Integracja | Przetwarza dane generuje raport i sprząta fixtures | 15/15/55 | Export-Csv (LOCAL_FIXTURE_CANDIDATE), Remove-Item (LOCAL_FIXTURE_CANDIDATE) |

## M08 — Remoting i granice tożsamości (180 min)

Cel nadrzędny: M08-LO01; źródła: 08; zależności: M05, M07.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M08-L01 Transport i tożsamość | Rozróżnia WSMan SSH Kerberos i double hop | 30/25/25 | Get-PSSession (WINDOWS_LAB_CANDIDATE), New-PSSession (WINDOWS_LAB_CANDIDATE) |
| M08-L02 Zdalne wykonanie | Weryfikuje tożsamość i usuwa własną sesję | 20/25/55 | Invoke-Command (WINDOWS_LAB_CANDIDATE), Remove-PSSession (WINDOWS_LAB_CANDIDATE) |

## M09 — Azure PowerShell (120 min)

Cel nadrzędny: M09-LO01; źródła: 09; zależności: M07.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M09-L01 Kontekst Azure | Analizuje syntetyczny tenant i subscription | 25/15/20 | Get-AzContext (OFFLINE_REFERENCE), Get-AzSubscription (OFFLINE_REFERENCE) |
| M09-L02 Plan VM i cleanup | Tworzy offline plan operacji i warunki usunięcia | 20/15/25 | Get-AzVM (OFFLINE_REFERENCE), Stop-AzVM (OFFLINE_REFERENCE), Remove-AzResourceGroup (OFFLINE_REFERENCE) |

## M10 — Microsoft 365 i Microsoft Graph (120 min)

Cel nadrzędny: M10-LO01; źródła: 10; zależności: M07.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M10-L01 Graph i uprawnienia | Dobiera zakres do operacji na danych fikcyjnych | 25/15/20 | Get-MgContext (OFFLINE_REFERENCE), Get-MgUser (OFFLINE_REFERENCE), Get-MgSubscribedSku (OFFLINE_REFERENCE) |
| M10-L02 Workloads M365 | Rozróżnia autoryzację Exchange SPO i Teams | 25/15/20 | Connect-ExchangeOnline (OFFLINE_REFERENCE), Connect-SPOService (OFFLINE_REFERENCE), Connect-MicrosoftTeams (OFFLINE_REFERENCE) |

## M11 — Jobs i harmonogramy (150 min)

Cel nadrzędny: M11-LO01; źródła: 11; zależności: M07.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M11-L01 Jobs i wyniki | Uruchamia odbiera i usuwa własne lokalne zadanie | 20/20/35 | Start-Job (LOCAL_FIXTURE_CANDIDATE), Receive-Job (LOCAL_FIXTURE_CANDIDATE), Wait-Job (LOCAL_FIXTURE_CANDIDATE), Remove-Job (LOCAL_FIXTURE_CANDIDATE) |
| M11-L02 Harmonogramy | Projektuje harmonogram i tożsamość wykonania | 20/15/40 | Get-ScheduledTask (WINDOWS_LAB_CANDIDATE), Register-ScheduledTask (DESIGN_ONLY), New-ScheduledTaskAction (DESIGN_ONLY) |

## M12 — Advanced Functions (240 min)

Cel nadrzędny: M12-LO01; źródła: autorskie; zależności: M07.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M12-L01 Kontrakty funkcji | Projektuje parametry i pipeline binding | 30/30/60 | Get-Command (LOCAL_FIXTURE_CANDIDATE), Get-Help (LOCAL_FIXTURE_CANDIDATE) |
| M12-L02 ShouldProcess | Implementuje funkcję z kontrolą skutków ubocznych | 25/25/70 | Write-Verbose (LOCAL_FIXTURE_CANDIDATE), Write-Error (LOCAL_FIXTURE_CANDIDATE) |

## M13 — Moduły i dystrybucja (240 min)

Cel nadrzędny: M13-LO01; źródła: autorskie; zależności: M12.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M13-L01 Struktura modułu | Rozdziela funkcje i eksporty | 25/35/60 | New-ModuleManifest (LOCAL_FIXTURE_CANDIDATE), Export-ModuleMember (LOCAL_FIXTURE_CANDIDATE) |
| M13-L02 Import i wersje | Waliduje manifest i import lokalny | 25/30/65 | Test-ModuleManifest (LOCAL_FIXTURE_CANDIDATE), Import-Module (LOCAL_FIXTURE_CANDIDATE), Get-Module (LOCAL_FIXTURE_CANDIDATE) |

## M14 — Błędy, retry i obserwowalność (180 min)

Cel nadrzędny: M14-LO01; źródła: autorskie; zależności: M12.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M14-L01 Semantyka błędów | Rozróżnia błędy kończące i niekończące | 25/25/40 | Write-Error (LOCAL_FIXTURE_CANDIDATE), Get-Error (LOCAL_FIXTURE_CANDIDATE) |
| M14-L02 Retry i logowanie | Projektuje ograniczony retry na fixture | 25/20/45 | Start-Sleep (LOCAL_FIXTURE_CANDIDATE), Write-Information (LOCAL_FIXTURE_CANDIDATE) |

## M15 — Pester i testowanie (240 min)

Cel nadrzędny: M15-LO01; źródła: autorskie; zależności: M13, M14.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M15-L01 Kontrakty i mocki | Pisze testy funkcji bez zewnętrznych skutków | 25/35/60 | Describe (DEPENDENCY_CANDIDATE), It (DEPENDENCY_CANDIDATE), Should (DEPENDENCY_CANDIDATE), Mock (DEPENDENCY_CANDIDATE) |
| M15-L02 Przypadki negatywne | Sprawdza walidację odmowę i cleanup | 25/30/65 | Invoke-Pester (DEPENDENCY_CANDIDATE), BeforeEach (DEPENDENCY_CANDIDATE), AfterEach (DEPENDENCY_CANDIDATE) |

## M16 — PSScriptAnalyzer i jakość (180 min)

Cel nadrzędny: M16-LO01; źródła: autorskie; zależności: M13.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M16-L01 Reguły jakości | Odczytuje wyniki analizatora i uzasadnia wyjątki | 25/25/50 | Invoke-ScriptAnalyzer (DEPENDENCY_CANDIDATE), Get-ScriptAnalyzerRule (DEPENDENCY_CANDIDATE) |
| M16-L02 Bramka statyczna | Naprawia kod i definiuje warunek jakości | 20/25/35 | Invoke-ScriptAnalyzer (DEPENDENCY_CANDIDATE) |

## M17 — Sekrety i bezpieczeństwo (360 min)

Cel nadrzędny: M17-LO01; źródła: autorskie; zależności: M07, M12.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M17-L01 Granice sekretów | Rozróżnia magazyn tożsamość i ACL | 40/40/100 | Get-SecretVault (DEPENDENCY_CANDIDATE), Get-SecretInfo (DEPENDENCY_CANDIDATE) |
| M17-L02 Odmowa i cleanup | Testuje wyłącznie syntetyczny sekret i bezpieczne logi | 40/40/100 | Set-Secret (DEPENDENCY_CANDIDATE), Get-Secret (DEPENDENCY_CANDIDATE), Remove-Secret (DEPENDENCY_CANDIDATE) |

## M18 — REST API i Graph (360 min)

Cel nadrzędny: M18-LO01; źródła: autorskie; zależności: M14, M17.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M18-L01 HTTP i kontrakt | Interpretuje statusy JSON i paginację na lokalnym mocku | 40/40/100 | Invoke-RestMethod (LOCAL_FIXTURE_CANDIDATE), ConvertFrom-Json (LOCAL_FIXTURE_CANDIDATE) |
| M18-L02 Graph i retry | Obsługuje limity i błędy bez live Graph | 40/40/100 | Invoke-WebRequest (LOCAL_FIXTURE_CANDIDATE), Start-Sleep (LOCAL_FIXTURE_CANDIDATE), Invoke-MgGraphRequest (OFFLINE_REFERENCE) |

## M19 — Git i CI/CD (360 min)

Cel nadrzędny: M19-LO01; źródła: autorskie; zależności: M15, M16.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M19-L01 Git i przegląd zmian | Buduje lokalny branch i analizuje diff | 45/45/90 | git (DEPENDENCY_CANDIDATE) |
| M19-L02 CI/CD | Projektuje pipeline testów bez sekretów | 40/40/100 | Invoke-Pester (DEPENDENCY_CANDIDATE), Invoke-ScriptAnalyzer (DEPENDENCY_CANDIDATE) |

## M20 — SQL Server Automation (720 min)

Cel nadrzędny: M20-LO01; źródła: autorskie; zależności: M13, M17.

| Lekcja | Cel | T/D/P | Kandydaci (tryb) |
|---|---|---|---|
| M20-L01 Połączenie i metadane | Projektuje szyfrowane połączenie i odczyt metadanych | 45/45/90 | Invoke-Sqlcmd (DEPENDENCY_CANDIDATE), Get-SqlInstance (DEPENDENCY_CANDIDATE) |
| M20-L02 Inwentaryzacja i monitoring | Raportuje bazy pliki joby i błędy | 45/45/90 | Invoke-Sqlcmd (DEPENDENCY_CANDIDATE), Get-SqlDatabase (DEPENDENCY_CANDIDATE) |
| M20-L03 Bezpieczne operacje DBA | Projektuje preflight backup i kontrolę skutków | 45/45/90 | Backup-SqlDatabase (DESIGN_ONLY), Invoke-Sqlcmd (DEPENDENCY_CANDIDATE) |
| M20-L04 Projekt końcowy | Buduje raport DBA z testami i ograniczeniami | 30/45/105 | Invoke-Pester (DEPENDENCY_CANDIDATE), Invoke-Sqlcmd (DEPENDENCY_CANDIDATE) |
