# WU-01 — acceptance

Status przed akceptacją operatora: NOT RUN na Windows. Żaden test live ani offline PowerShell nie został wykonany na maszynie użytkownika w ramach przygotowania tego commitu.

1. Na Windows z PowerShell 7.6 uruchom skrypt Tests/Test-WU01.ps1. Oczekuj WU-01: PASS, kod procesu 0, bez pozostawionych plików tymczasowych. Testy obejmują projekcję źródeł, daty, stany nieznane, raporty i brak nadpisania.
2. Uruchom Inventory -Local. Porównaj wersję/build z Get-CimInstance Win32_OperatingSystem i zbiorem HotFixID z Get-HotFix. Dwa odczyty mogą się różnić, gdy równolegle działa servicing – oznacz jako nieporównywalne i powtórz za zgodą.
3. Opcjonalnie na zatwierdzonym lokalnym hoście uruchom -IncludePackages -IncludeHistory -HistoryLimit 20. Porównaj pakiety i ich stany z Get-WindowsPackage -Online, a historię z Windows Update history. Nie zmieniaj konfiguracji usługi, nie uruchamiaj wyszukiwania aktualizacji i nie instaluj niczego. Error oznacza nieudany odczyt, nie brak aktualizacji. Partial jest oczekiwany, jeśli historia jest większa niż limit.
4. Z zatwierdzonymi uprawnieniami utwórz jedną istniejącą sesję CIM do serwera testowego. Uruchom -CimSession $session. Porównaj OS/QFE z lokalnym odczytem tego samego hosta. DISM/WUA mają status NotRequested. Usuń tylko własną sesję. Nie wywołuj negatywnych testów uprawnień/firewall na produkcji.
5. Wyeksportuj JSON/CSV do nowego lokalnego katalogu poza repo. Potwierdź istnienie plików, wiersze SourceSummary dla wszystkich źródeł, zgodność danych i odmowę ponownego zapisu na tę samą ścieżkę. Nie przesyłaj raportu z rzeczywistymi nazwami do publicznego repo.

Akceptacja WU-01 nie dowodzi kompletnego patch compliance. Wymaga udokumentowania wersji PowerShell/Windows, zakresu źródeł, PASS/FAIL/NOT RUN dla każdego kroku i ewentualnych rozbieżności. Błędy i ograniczenia pozostają jawne. Wydanie GA wymaga osobnego testu laboratoryjnego systemów i decyzji.
