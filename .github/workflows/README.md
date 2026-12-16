# CI/CD

Ogólnorepozytoryjna automatyzacja planowana w Phase 11. Poniższe workflow modułowe są odrębnymi bramkami jakości.

Wyjątek modułowy SPN-06: `spn-audit-quality.yml` — offline gate dla zmian SPN Audit oraz ręcznego uruchomienia. Nie wykonuje integracji AD. Wymaga runnera z PowerShell 7.6+ i dostępu do PSGallery dla przypiętych zależności. Pozostałe repozytoryjne CI/CD nadal planowane w Phase 11.

WU-04B: `windows-update-audit-quality.yml` — Windows-hosted offline gate dla zmian Windows Update Audit w PR do main i push na main oraz manual dispatch. Sprawdza PowerShell Core 7.4+, składnię źródeł workera w Desktop 5.1, regresję WU-01–03D, AST, Pester i PSScriptAnalyzer. Przypięte zależności instalowane tylko w runnerze, brak dostępu do produkcyjnej infrastruktury w scenariuszu testowym. Weryfikacja rzeczywistego przebiegu Actions pozostaje odrębna od testu lokalnego. Nie konfiguruje branch protection.

WU-04C: Windows Update Audit quality workflow rozszerzony o kontrolę manifestu preview, pakietu DOCX oraz syntetyczne laboratorium bez połączeń z serwerami.
