# WU-01 — acceptance

Status: **VERIFIED offline i pozytywny lokalny odczyt, Preview**. Operator potwierdził na Windows (PowerShell 7.6.11 Core), commit `648c4c07a7369dc7da836f41eff8d288e1147de8`:

| Bramka | Wynik |
|---|---|
| Tests/Test-WU01.ps1 | PASS, czyste working tree |
| Local OperatingSystem | Observed, 1 rekord |
| Local QFE | Observed, 5 rekordów, daty znormalizowane |
| Local DISM | Observed, 189 pakietów po powtórzeniu w podwyższonej sesji |
| Local WUAHistory | Observed, 25/25 zdarzeń |
| JSON/CSV/WhatIf/no-overwrite | PASS syntetycznie |
| Bezpośrednie porównanie QFE z Get-HotFix | NOT RUN / nie potwierdzono |
| Zdalny CIM | NOT RUN |
| Eksport danych rzeczywistych | NOT RUN |
| Windows Server/FCI oraz negatywne testy live | NOT RUN |

Pierwsze wywołanie DISM zwróciło Error / ReadFailed. Operator potwierdził podwyższone uprawnienia, natywny cmdlet DISM 3.0 zwrócił 189 pakietów, a `dism.exe /Online /Get-Packages /Format:Table` zakończył się kodem 0. Ponowny audyt modułem w tej samej sesji zwrócił 189 pakietów. Przyczyna pierwotnego błędu nie została jednoznacznie udowodniona (zmienił się kontekst sesji i dostępność modułu DISM). Nie wprowadzano zmian kodu ani konfiguracji Windows. Liczby są obserwacjami lokalnego testu, nie wymaganymi wartościami dla innych maszyn.

Bramka pozwala scalić kod jako Preview; nie stanowi pełnej akceptacji integracji ani GA. Poniżej procedura pozostałych i powtarzalnych testów.

1. Na Windows z PowerShell 7.6 uruchom skrypt Tests/Test-WU01.ps1. Oczekuj WU-01: PASS, kod procesu 0, bez pozostawionych plików tymczasowych. Testy obejmują projekcję źródeł, daty, stany nieznane, raporty i brak nadpisania.
2. Uruchom Inventory -Local. Porównaj wersję/build z Get-CimInstance Win32_OperatingSystem i zbiorem HotFixID z Get-HotFix. Dwa odczyty mogą się różnić, gdy równolegle działa servicing – oznacz jako nieporównywalne i powtórz za zgodą.
3. Opcjonalnie na zatwierdzonym lokalnym hoście uruchom -IncludePackages -IncludeHistory -HistoryLimit 20. Porównaj pakiety i ich stany z Get-WindowsPackage -Online, a historię z Windows Update history. Nie zmieniaj konfiguracji usługi, nie uruchamiaj wyszukiwania aktualizacji i nie instaluj niczego. Error oznacza nieudany odczyt, nie brak aktualizacji. Partial jest oczekiwany, jeśli historia jest większa niż limit.
4. Z zatwierdzonymi uprawnieniami utwórz jedną istniejącą sesję CIM do serwera testowego. Uruchom -CimSession $session. Porównaj OS/QFE z lokalnym odczytem tego samego hosta. DISM/WUA mają status NotRequested. Usuń tylko własną sesję. Nie wywołuj negatywnych testów uprawnień/firewall na produkcji.
5. Wyeksportuj JSON/CSV do nowego lokalnego katalogu poza repo. Potwierdź istnienie plików, wiersze SourceSummary dla wszystkich źródeł, zgodność danych i odmowę ponownego zapisu na tę samą ścieżkę. Nie przesyłaj raportu z rzeczywistymi nazwami do publicznego repo.

Akceptacja WU-01 nie dowodzi kompletnego patch compliance. Wymaga udokumentowania wersji PowerShell/Windows, zakresu źródeł, PASS/FAIL/NOT RUN dla każdego kroku i ewentualnych rozbieżności. Błędy i ograniczenia pozostają jawne. Wydanie GA wymaga osobnego testu laboratoryjnego systemów i decyzji.
