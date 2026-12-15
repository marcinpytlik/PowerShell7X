# Live Extensions — 031–052

Dodatki do zamrożonej wersji v1.0.0-training. Uruchamiane bezpośrednio, poza katalogiem 001–030 i standardowym runnerem. Nie zmieniamy kontraktu 30 demonstracji / 196 min. Dodatkowe 14 min. Status 031–032: operator potwierdził poprawne wykonanie; szczegółowe logi nie zostały przekazane. 033–052: smoke 20/20 PASS na 7d0d9d0; ponowny smoke po sześciu poprawkach na a2a5660: 20/20 PASS, składnia 57/57 PASS.

| Id | Temat | Czas | Instrukcja |
|---|---|---:|---|
| 031 | Lokalny rejestr pakietów skryptów (PSResourceGet) | 7 min | [README](Demo-031-LocalRepository/README.md) |
| 032 | Authenticode od utworzenia certyfikatu | 7 min | [README](Demo-032-SigningFromScratch/README.md) |

Uruchamiaj na zatwierdzonym Windows LAB, nie na produkcji. Nie instalujemy modułów, nie zmieniamy ExecutionPolicy ani magazynów zaufania. Demo 031 tymczasowo rejestruje repozytorium użytkownika; Demo 032 tworzy i usuwa certyfikat w CurrentUser/My. Przed zajęciami wykonaj test składni; 031–032 zostały zaakceptowane przez operatora.

[Demo 033–052 — Real-World Administration & Incidents](REAL-WORLD-TRACKS.md). Uruchom Test-RealWorld.ps1 przed zajęciami. Dodatkowe 140 min; razem 52 demo / 350 min (30 podstawowych + 22 dodatki).

[Akceptacja rozszerzeń](ACCEPTANCE.md).
