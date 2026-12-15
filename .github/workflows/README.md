# CI/CD

Automatyzacja planowana w Phase 11. Obecnie brak aktywnego workflow; test fundamentu uruchamiany lokalnie.

Wyjątek modułowy SPN-06: `spn-audit-quality.yml` — offline gate dla zmian SPN Audit oraz ręcznego uruchomienia. Nie wykonuje integracji AD. Wymaga runnera z PowerShell 7.6+ i dostępu do PSGallery dla przypiętych zależności. Pozostałe repozytoryjne CI/CD nadal planowane w Phase 11.
