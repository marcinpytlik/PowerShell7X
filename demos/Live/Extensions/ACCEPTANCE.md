# Live Extensions — acceptance

2026-12-15. Operator potwierdził poprawne wykonanie 031–032 (bez szczegółowego logu). Dla 033–052 dostarczył log smoke z commitu `7d0d9d01d09cb89f5ed886ca99a050bec810e4e2`: parser 57 skryptów PASS, wszystkie 20 demonstracji PASS, kontrola zbioru zasobów tymczasowych PASS. Brak wyjścia git status --short. Dane symulowane i lokalne fikstury; opcjonalne rzeczywiste odczyty nie były objęte smoke.

## Korekta prezentacji

034, 039, 048, 049, 050, 052: rozdzielono tabelę i podsumowanie przez Format-Table/Format-List oraz Out-Host, z nagłówkami sekcji. Obliczenia, dane wejściowe, asercje i sprzątanie bez zmian. Te sześć demonstracji ma teraz kontrakt wyjścia konsolowego, nie strumień surowych obiektów. Ponowne wykonanie na commicie `a2a5660fa0f7d9b7c00b621f5a21c5e7af88c027` potwierdzone logiem operatora z 15 grudnia 2026: 57 skryptów parser PASS, 20/20 PASS, wszystkie sześć podsumowań czytelne, working tree clean, main zgodny z origin/main. Tag `v1.1.0-training` opublikowany przez operatora na tym commicie. Zakres: akceptacja szkoleniowa, nie pełna regresja. Operator polecił poprawkę i merge do main bez kolejnej fazy. Tag v1.0.0-training pozostaje niezmieniony. Nie deklarujemy pełnej regresji ani gotowości produkcyjnej.

Ponowna kontrola: `./demos/Live/Test-Demos.ps1` i `./demos/Live/Extensions/Test-RealWorld.ps1`.

## Dowody końcowe

- 034: FreeGiB=450, GrowthGiBPerDay=25, DaysToZero=18, DaysToReserve=14.
- 039: FilesScanned=4, FilesHashed=3, Deleted=0.
- 048: NETWORK_PATH_OR_FILTERING, RootCause=UNKNOWN.
- 049: FreeDropGiB=80, AccountedGiB=75, UnexplainedGiB=5.
- 050: UNCLEAN_SHUTDOWN_INDICATED, RootCause=UNKNOWN.
- 052: CONFIG_DRIFT, RootCause=UNKNOWN, ChangesPerformed=0.

Tag pozostaje na przetestowanym kodzie; niniejsza aktualizacja dokumentacji jest późniejsza. Opcjonalne odczyty Windows poza smoke. GitHub Release jako osobny obiekt nie jest potwierdzony.
