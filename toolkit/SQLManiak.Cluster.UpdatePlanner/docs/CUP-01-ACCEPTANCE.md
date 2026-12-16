# CUP-01 — Foundation, WSFC evidence & maintenance window proposal

Wersja 0.1.0-preview, kandydat. Dwa eksporty, brak ładowania providera przy imporcie, jawne odczyty trzech cmdletów FailoverClusters w dwóch sekwencyjnych próbkach. Nie instalujemy ani nie uruchamiamy zmian na klastrze.

## Kryteria offline

- Węzeł właściciela działającej roli SQL FCI = Active -> niedziela 00:00-03:00.
- Węzeł Up bez działającej roli SQL FCI = Passive -> piątek 22:00-sobota 00:00.
- Poprawna data, offset, UTC i faktyczne minuty; test zmiany czasu.
- Active-active: oba okna niedzielne, brak zgody na równoległość.
- Brak SQL, częściowa/zmieniona topologia, węzeł Down, rola Offline, niespójne ownership, stary/przyszły pomiar: brak okien.
- Zduplikowana tożsamość lub niepoprawna data odrzucona; rozpoczęte okno zablokowane.
- AST trzech jawnych komend klastra, pozostałe grupy widoczne.

Uruchom Tests/Test-CUP01.ps1 w PowerShell 7.4+; oczekiwany CUP-01: PASS. Nie wymaga klastra.

## Dodatni test operatora (wyłącznie odczyt)

1. Sprawdź czystą rewizję Git oraz dostęp do FailoverClusters na autoryzowanej stacji/serwerze z pwsh.
2. Użyj jednego zatwierdzonego klastra FCI, wybierz realny nadchodzący piątek. Porównaj wynik SqlRoles i właścicieli z Failover Cluster Manager lub Get-ClusterGroup/Resource.
3. Potwierdź oba terminy, poprawną strefę, obecność OtherOwnedGroups i brak zatwierdzenia równoległego działania.
4. Jeżeli obie role aktywne, spodziewaj się dwóch niedzielnych propozycji, nie planuj równoległej aktualizacji.
5. Przy braku dostępu lub rozbieżności nie osłabiaj zabezpieczeń ani nie wywołuj failover w celu testu. Raportuj tylko status bez infrastrukturalnych nazw.

Live integration NOT RUN podczas przygotowania. Nie twierdź, że stan WSFC jest atomowy lub przyszła aktywność węzłów została zagwarantowana; klasyfikacja jest chwilowa i obejmuje rozpoznane FCI, nie wszystkie obciążenia. Quorum, possible owners, failover readiness, approval, HTML/CSV i planowanie sekwencyjne pozostają odrębnymi etapami.
