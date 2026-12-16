# SQLManiak.Cluster.UpdatePlanner

0.2.0 Preview — CUP-01–07, kandydat do jednego testu integracyjnego. Odczytowe przygotowanie propozycji okien aktualizacji fizycznych węzłów WSFC z rolami SQL Server FCI. Bez instalacji, restartów, failover, zmiany quorum, drain, schedulerów, powiadomień automatycznych lub zatwierdzenia produkcyjnego.

## Zasada

| Wynik obserwacji | Proponowane okno (Europe/Warsaw) |
|---|---|
| Passive — węzeł Up, brak przypisanej działającej roli SQL FCI | Piątek 22:00 – sobota 00:00 |
| Active — węzeł Up, co najmniej jedna działająca rola SQL FCI | Niedziela 00:00 – 03:00 |
| Unknown — dowody niepełne, wzajemnie sprzeczne, niestabilne lub przeterminowane | Brak okna, blokada |

Kolektor czyta dwukrotnie listę węzłów, grup i zasobów. Porównuje zapisane obserwacje, nie jest to atomowa blokada klastra. SQL FCI wykrywane po dokładnej wartości ResourceType = 'SQL Server', z potwierdzeniem OwnerGroup i OwnerNode oraz stanu Online grupy i zasobu. Nie klasyfikuje Availability Groups ani innych obciążeń jako SQL FCI. Sprawdź kompletność rozpoznania ról. OtherOwnedGroups pokazuje pozostałe grupy należące do węzła (również grupy infrastrukturalne); Passive nie oznacza braku wszystkich zadań na serwerze. Brak wykrytych zasobów SQL, niestabilny odczyt, jakikolwiek węzeł nie-Up, brak dwóch węzłów, niespójny właściciel lub nieonline SQL powodują blokadę całego klastra. Błąd odczytu kończy operację bez planu.

## Uruchomienie

PowerShell 7.4+ Core na Windows, dostępny FailoverClusters, uprawniony operator i dostęp do klastra. Import modułu planera nie ładuje FailoverClusters. Dopiero jawne Get-SqlManiakClusterObservation inicjuje provider; zgodność FailoverClusters z konkretnym hostem PowerShell i uprawnienia należy zweryfikować. W razie błędu nie omijaj polityki dostępu.

```powershell
Import-Module ./toolkit/SQLManiak.Cluster.UpdatePlanner/SQLManiak.Cluster.UpdatePlanner.psd1 -Force
# Podstaw nazwę autoryzowanego klastra i świadomie wybierz piątek.
$obs = Get-SqlManiakClusterObservation -Cluster 'WSFC-LAB'
$plan = $obs | New-SqlManiakClusterUpdatePlan -Friday '2026-12-18'
$plan | Format-Table Node,NodeState,SqlActivity,PlanStatus,WindowStartLocal,WindowEndLocal
$plan | Format-List Node,SqlRoles,OtherOwnedGroups,Reason,SameWindowNodeCount,RequiresReview
```

Data -Friday jest obowiązkowa; format yyyy-MM-dd. Niedziela jest dwa dni później. Domyślna strefa Europe/Warsaw; alternatywnie jawnie -TimeZoneId zgodny z systemem, np. 'Central European Standard Time' na Windows. Początek/koniec w ISO 8601 mają offset; UTC i rzeczywista długość w minutach uwzględniają zmianę czasu. Niejednoznaczne lub nieistniejące końce okna odrzucane. Okno, które się już rozpoczęło, nie jest proponowane. Dowody domyślnie świeże maksymalnie 10 min (cały okres odczytu). Parametr AsOfUtc służy testom i ocenie offline; w rzeczywistym planowaniu używaj domyślnego bieżącego czasu.

Dla czterech zatwierdzonych klastrów można wywołać kolejno kolektor i planer (bez równoległego wykonywania aktualizacji):

```powershell
$friday = '2026-12-18'
$clusters = @('WSFC-LAB1','WSFC-LAB2')
foreach ($cluster in $clusters) {
    try {
        Get-SqlManiakClusterObservation -Cluster $cluster |
            New-SqlManiakClusterUpdatePlan -Friday $friday
    } catch { Write-Warning "Brak planu dla $cluster; sprawdz odczyt lub dane." }
}
```

Każdy wynik jest jedynie propozycją. Gdy oba węzły są aktywne, oba otrzymają niedzielę, a SameWindowNodeCount wskazuje nakładające się propozycje. NIGDY nie oznacza to zgody na równoczesną aktualizację. Analogicznie dla wielu pasywnych węzłów. Wymagane osobne zatwierdzenie kolejności, weryfikacja quorum, possible owners, dostępności innych obciążeń, pojemności, backupów i planu awaryjnego. Ponów odczyt bezpośrednio przed każdym oknem i każdą zmianą; jeżeli właściciele ról się zmienią, uzgodnij aktualizację planu. Nie jest to dowód gotowości do failover.

## Testy offline

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.Cluster.UpdatePlanner/Tests/Test-CUP02-07.ps1
```

Bramka obejmuje syntetyczne obserwacje; nie wywołuje providera live. Szczegóły: [CUP-01-ACCEPTANCE.md](docs/CUP-01-ACCEPTANCE.md).

Źródła API: [Get-ClusterNode](https://learn.microsoft.com/powershell/module/failoverclusters/get-clusternode), [Get-ClusterGroup](https://learn.microsoft.com/powershell/module/failoverclusters/get-clustergroup), [Get-ClusterResource](https://learn.microsoft.com/powershell/module/failoverclusters/get-clusterresource).


## Kompletny przepływ CUP-02–07

1. Zbiorczy plan: do 64 jawnie podanych klastrów. Kolekcja sekwencyjna, brak automatycznego wykrywania domeny. Błąd klastra nie usuwa pozostałych; zachowujemy ClusterResults z powodem oraz Plan z węzłami.

```powershell
$clusters = @('WSFC-LAB1','WSFC-LAB2')
$friday = '2026-12-18' # zmień na świadomie wybrany nadchodzący piątek
$schedule = Get-SqlManiakClusterUpdateSchedule -ClusterName $clusters -Friday $friday
$schedule.ClusterResults | Format-Table
$schedule.Plan | Format-Table Cluster,Node,SqlActivity,PlanStatus,WindowStartLocal,WindowEndLocal
```

Dane syntetyczne lub uprzednio dostarczone obiekty można przekazać przez -Observation (bez połączeń). PortfolioSameWindowNodeCount zawiera łączną liczbę węzłów o identycznych proponowanych granicach UTC. Nie ustala kolejności ani zgody na równoległość.

2. Dodatkowe dowody przed zatwierdzeniem (CUP-03):

```powershell
$obs = Get-SqlManiakClusterObservation -Cluster 'WSFC-LAB1'
$safety = Get-SqlManiakClusterSafetyObservation -Observation $obs
Test-SqlManiakClusterSafetyEvidence -Observation $obs -SafetyObservation $safety |
    Format-Table Node,QuorumEvidence,EngineOwnerEvidence,QuorumHealth,FailoverReadiness
```

Get-ClusterQuorum odczytuje konfigurację, nie potwierdza zdrowia quorum. Get-ClusterOwnerNode odczytuje możliwych właścicieli zasobu silnika SQL Server. Wspólny kandydat tylko dla zasobów silnika nie dowodzi możliwości przeniesienia całej grupy, zależności dysków, sieci, pojemności, backupu ani failover readiness. Osobna obserwacja nie jest atomowa z planem. Weryfikuj pełne wymagania niezależnie; oba pola QuorumHealth i FailoverReadiness pozostają NotAssessed. Gdy odmowa lub brak danych, Unknown; brak autorozwiązywania problemów.

3. Windows Update Audit (CUP-04): użyj już zebranej inwentaryzacji z modułu SQLManiak.Windows.UpdateAudit. Nie wywołujemy go automatycznie. Dokładne dopasowanie obserwowanej nazwy fizycznej, bez zgadywania skrótów DNS/aliasów. Podwójne nazwy i nieaktualne rekordy -> Unknown. BuildStatus Observed oraz RebootAssessment pozostają dowodami, WindowsCompliance = NotAssessed. Nie zmieniamy klasyfikacji lub okien.

```powershell
# $windowsInventory = uprzednio zebrane obiekty (nie CSV/raport)
$enriched = Add-SqlManiakClusterWindowsEvidence -Schedule $schedule -Inventory $windowsInventory
$enriched.Plan | Format-Table Cluster,Node,WindowsFullBuild,WindowsRebootAssessment,WindowsEvidenceStatus
```

4. Raportowanie CUP-05. Wybierz istniejący kontrolowany lokalny katalog, bez udziałów i przekierowań. Unikalne nazwy, bez nadpisywania. CSV UTF-8 z BOM do Excel, a nie natywny XLSX; Text jest treścią do ręcznego przekazania, nie wysyła wiadomości. Użyj $schedule albo $enriched.

```powershell
$opts = @{ Schedule=$schedule }
Export-SqlManiakClusterUpdateSchedule @opts -Format HTML -Path 'C:\Audit\schedule.html'
Export-SqlManiakClusterUpdateSchedule @opts -Format CSV -Path 'C:\Audit\schedule.csv'
Export-SqlManiakClusterUpdateSchedule @opts -Format JSON -Path 'C:\Audit\schedule.json'
Export-SqlManiakClusterUpdateSchedule @opts -Format Text -Path 'C:\Audit\mail-draft.txt'
```

Raporty zawierają podsumowania także dla klastrów bez planu. HTML nie ma skryptów i zasobów zewnętrznych. CSV łagodzi typowe formuły, nadal traktuj dane jako wrażliwe. Nie publikuj raportów z rzeczywistymi nazwami. JSON jest raportem obserwacji, nie podpisanym zatwierdzeniem ani mechanizmem importu wykonywalnej konfiguracji.

5. Przed każdym oknem lub ręcznie zatwierdzoną zmianą (CUP-06):

```powershell
$current = Get-SqlManiakClusterUpdateSchedule -ClusterName $clusters -Friday $friday
Compare-SqlManiakClusterUpdateSchedule -Before $schedule -After $current |
    Format-Table Cluster,Node,ComparisonStatus,Reason
```

Changed — ponowne uzgodnienie; Unknown — brak wystarczających dowodów; UnchangedObserved — tylko równość porównanych pól, nie pozwolenie na zmianę. Porównanie dotyczy dwóch obiektów w pamięci, nie odtwarza harmonogramu z CSV/HTML. Nie porównuje zdrowia quorum, Windows compliance ani gotowości do failover. Jeśli piątkowe okno już minęło, piątkowy węzeł ma status Blocked w nowym odczycie.

## Jedna akceptacja przed wdrożeniem

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.Cluster.UpdatePlanner/Tests/Test-CUP02-07.ps1
```

Bramka obejmuje CUP-01 oraz wszystkie kolejne syntetyczne testy. Operator wykona dopiero po ukończeniu modułu pojedynczy test odczytowy i porówna stan z Failover Cluster Manager; nie ma żadnych automatycznych zmian. [Runbook i checklista](docs/CUP-02-07-RUNBOOK-PL.md). Źródła API: [Get-ClusterQuorum](https://learn.microsoft.com/powershell/module/failoverclusters/get-clusterquorum), [Get-ClusterOwnerNode](https://learn.microsoft.com/powershell/module/failoverclusters/get-clusterownernode).
