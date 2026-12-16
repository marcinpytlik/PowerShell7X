# SQLManiak.Cluster.UpdatePlanner

0.1.0 Preview — CUP-01. Odczytowe przygotowanie propozycji okien aktualizacji fizycznych węzłów WSFC z rolami SQL Server FCI. Bez instalacji, restartów, failover, zmiany quorum, drain, schedulerów, powiadomień automatycznych lub zatwierdzenia produkcyjnego.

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
pwsh -NoProfile -File ./toolkit/SQLManiak.Cluster.UpdatePlanner/Tests/Test-CUP01.ps1
```

Bramka obejmuje syntetyczne obserwacje; nie wywołuje providera live. Szczegóły: [CUP-01-ACCEPTANCE.md](docs/CUP-01-ACCEPTANCE.md).

Źródła API: [Get-ClusterNode](https://learn.microsoft.com/powershell/module/failoverclusters/get-clusternode), [Get-ClusterGroup](https://learn.microsoft.com/powershell/module/failoverclusters/get-clustergroup), [Get-ClusterResource](https://learn.microsoft.com/powershell/module/failoverclusters/get-clusterresource).
