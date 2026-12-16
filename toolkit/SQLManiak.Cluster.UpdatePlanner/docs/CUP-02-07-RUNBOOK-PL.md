# Runbook administratora — SQLManiak.Cluster.UpdatePlanner

Wersja 0.2.0 Preview. Wszystkie prace deweloperskie i testy syntetyczne bez dostępu do realnego klastra. Test live dopiero po dostarczeniu pełnego kandydata. Nie jest to zatwierdzenie aktualizacji, failover ani restartu.

## 1. Przygotowanie

- Z zatwierdzonej rewizji skopiuj katalog modułu z manifestem, psm1, Private, Tests i dokumentacją na uprawnioną stację/serwer.
- Windows PowerShell 7.4+ Core, dostępny FailoverClusters, uprawnienia odczytu rzeczywistych klastrów. Nie instalujemy komponentów administracyjnych z modułu.
- Przeprowadź lokalną bramkę Tests/Test-CUP02-07.ps1; bez sieci i bez klastra, wyniki CUP-01–07.
- Wybierz datę piątku, właściwą strefę (domyślnie Europe/Warsaw) oraz listę fizycznych klastrów. Oddzielny lokalny katalog wyników z ACL. Nie używaj nazw instancji SQL zamiast klastra WSFC.

## 2. Jednorazowy test integracyjny (wyłącznie odczyt)

1. Import-Module przez ścieżkę do manifestu i Get-Command -Module SQLManiak.Cluster.UpdatePlanner.
2. Jeden zatwierdzony klaster: Get-SqlManiakClusterObservation; odczytaj Nodes, Groups, Resources. Zgodność z Failover Cluster Manager, wszystkie rzeczywiste SQL FCI rozpoznane po ResourceType SQL Server, OwnerNode zgodny. Przy rozbieżności zakończ bez planu.
3. New-SqlManiakClusterUpdatePlan -Friday z wybranym piątkiem. Up + brak roli SQL = pasywny -> piątek 22:00-sobota 00:00; właściciel działającej roli = aktywny -> niedziela 00:00-03:00. Offline, Paused, zmiana właściciela, błąd lub nieznane dowody nie dają zgody na zmianę.
4. Get-SqlManiakClusterSafetyObservation i Test-SqlManiakClusterSafetyEvidence. Zweryfikuj quorum config i możliwych właścicieli silnika z niezależnym odczytem. Nie zmieniaj quorum, właścicieli, portów, uprawnień, ról ani stanu klastra w ramach testu.
5. Kolejno odczytaj zatwierdzone klastry przez Get-SqlManiakClusterUpdateSchedule. Sprawdź każdy ClusterResults. Nie ignoruj Error, Partial i Blocked. Porównaj wiele ról w jednym klastrze i nakładanie się okien między klastrami.
6. Opcjonalnie dołącz istniejący wynik Windows Update Audit przez Add-SqlManiakClusterWindowsEvidence. Potwierdź dokładną nazwę fizyczną, daty i wartości build/reboot. Unknown nie oznacza braku poprawek.
7. Wyeksportuj do czterech unikalnych lokalnych plików (HTML, CSV do Excel, JSON i TXT). Upewnij się, że nie ma nadpisania i widoczne są wszystkie błędy. TXT jest szkicem treści, nie powiadomieniem wysłanym.
8. Powtórz odczyt z tą samą datą piątku oraz porównaj oba obiekty przez Compare-SqlManiakClusterUpdateSchedule. Nie wywołuj zmian tylko po to, by uzyskać Changed.
9. Odnotuj PASS/FAIL, wersję środowiska, liczbę poprawnie rozpoznanych klastrów, bez przekazywania nazw i raportów infrastruktury do repozytorium.

## 3. Przed każdym zatwierdzonym oknem

- Ponów odczyt, sprawdź stan SQL i wszystkich innych obciążeń. Plan jest propozycją, nie mechanizmem wykonawczym.
- Jeżeli węzły aktywne mają to samo okno, administrator ustala osobną wykonalną kolejność; nigdy nie aktualizuj obu tylko na podstawie wspólnego okna. Analogicznie dla wielu węzłów pasywnych.
- Osobna weryfikacja quorum i witness, pełnej konfiguracji possible owners wszystkich wymaganych zasobów, zależności, pojemności, replikacji, backupów i odtwarzania, gotowości do przełączenia, planu rollback oraz akceptacji zmiany. Program nie certyfikuje żadnego z tych warunków.
- Changed/Unknown w aktualnym porównaniu wymaga ponownego planu; UnchangedObserved nie gwarantuje przyszłego stanu.
- Nie wykonuj instalacji/restartu/failover przez moduł. Osobny proces zatwierdzonej zmiany organizacyjnej.

## 4. Granice

CUP-01 lokalnie offline PASS oraz GitHub Actions PASS. CUP-02–07 wymagają potwierdzenia pełnej bramki offline. Integracja rzeczywista wszystkich etapów NOT RUN przed przekazaniem; nie zakładaj zgodności konkretnego hosta FailoverClusters. Nie ma eksportu XLSX, transportu e-mail, automatycznego scheduler'a, przechowywania haseł, ani produkcyjnego zatwierdzania. CSV jest przeznaczony m.in. dla Excela. Dokumentacja API i przykłady w README.
