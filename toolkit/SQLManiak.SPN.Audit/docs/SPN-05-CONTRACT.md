# SPN-05 — Reporting & snapshots

## Granica bezpieczeństwa
Faza offline; żadnych połączeń, zmian AD ani komend naprawczych. Eksport jest zamierzonym zapisem lokalnym, wymaga jawnej absolutnej ścieżki bez UNC, istniejącego katalogu i poprawnego rozszerzenia. CreateNew nie nadpisuje istniejących plików; SupportsShouldProcess i WhatIf. Nie tworzymy katalogów ani ACL; operator wybiera dysk lokalny i chroni dane (mapowane dyski, dowiązania i ACL nie są audytowane). Przerwanie zapisu może zostawić niekompletny plik. SHA256 to suma kontrolna zapisanego pliku, nie podpis, gwarancja autentyczności ani szyfrowanie. Nie publikować artefaktów produkcyjnych w repo. Wartości wejściowe powinny pochodzić z kontraktów modułu; brak weryfikacji autentyczności recenzji, nie przekazywać sekretów.

## Export-SqlManiakSpnReport
- Classification v4 z potoku/parametru, Format HTML/CSV/JSON, Path. Odrzuca nieautoryzowany schemat lub AdModificationAuthorized różne od Boolean false, nieznane decyzje.
- JSON envelope v5 SpnClassificationReport: czas utworzenia, AdvisoryOnly, RowCounts (wiersze, nie unikalne SPN), Classification (pełne dostarczone obiekty i obserwacje). UTF-8 bez BOM.
- HTML samodzielny bez zasobów zewnętrznych/skryptów, CSP, wszystkie dynamiczne komórki kodowane HtmlEncode, podsumowanie i płaskie wiersze z referencjami. UTF-8.
- CSV płaskie wiersze, ConvertTo-Csv z nagłówkiem, UTF-8 BOM. Potencjalnie niebezpieczne ciągi zaczynające się od znaku formuły (również po whitespace) albo tab/CR/LF otrzymują apostrof; surową wartość zachowuje JSON. Ochrona zależy od importera, nie jest gwarancją dla każdego arkusza; importuj jako tekst. Raport nie jest plikiem poleceń.
- Zwraca Path i SHA256 po zapisie; WhatIf niczego nie zapisuje.

## Export-SqlManiakSpnSnapshot / Compare-SqlManiakSpnSnapshot
- Inventory v2 => JSON envelope v5 SpnInventorySnapshot z SnapshotId, CreatedUtc, Inventory. Nie zawiera surowego rekordu AD; nie weryfikuje prawdziwości wprowadzonych danych.
- Compare przyjmuje dwa deserializowane envelope. Porównuje ten sam niepusty GUID, dokładny SPN OrdinalIgnoreCase jako zbiór, po jednej widocznej obserwacji na właściciela w obu źródłach. Powtarzające się lub brakujące rekordy właściciela, niepełny snapshot, brak zwróconych wartości SPN => NotComparable. GUID bez identyfikacji liczony oddzielnie. NewlyObserved i NoLongerObserved to różnice obserwacji, nie dowód rejestracji/usunięcia. Zakres/domena/DC/czas mogą być różne; podajemy kontekst, żadnej deklaracji kompletności. Porównujemy obserwowane trzy flagi UAC, kiedy zwrócone w obu; nie porównujemy semantyki KCD, ACL RBCD ani efektywnej autoryzacji.

## New-SqlManiakSpnChangeRequest
- Classification v4; grupowanie dokładny GUID + raw SPN OrdinalIgnoreCase. Jedna rekomendacja dla unikalnego wiersza REMOVE-CANDIDATE. Powtórzone/sprzeczne wiersze, niepoprawne identyfikatory/referencje i przeterminowane lub niespójne daty blokują kandydata. Bieżące AsOfUtc domyślnie, czas historyczny do testów. Nadal nie potwierdzamy samodzielnie recenzji ani rejestracji w AD.
- Envelope v5 AdChangeReviewPacket, Candidates/Blocked, liczby, ApprovalStatus IndependentAdApprovalRequired, AdModificationAuthorized=False. Opcjonalny Path zapisuje JSON z CreateNew, bez komend modyfikujących AD.
- Administrator AD niezależnie sprawdza aktualny SPN/właściciela/wycofanie i zatwierdza zmianę z rollback poza modułem; DBA weryfikuje kolejną obserwację.

## Testy
Izolowane dane syntetyczne, unikalny katalog tymczasowy, usunięcie wyłącznie własnego katalogu w finally. Bez AD/DNS/TCP. Pozytywne i negatywne testy HTML/CSV/JSON, CreateNew, WhatIf, brak porównywalności, zmiany UAC, ponowiona/przeterminowana klasyfikacja. PSScriptAnalyzer/Pester w SPN-06.
