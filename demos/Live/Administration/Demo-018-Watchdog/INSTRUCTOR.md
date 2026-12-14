# Demo 018 — Service Watchdog — decyzje i symulacja

Czas: 6 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik potrafi oddzielić stan zaobserwowany od oczekiwanego, decyzję o reakcji od rzeczywistego wykonania i rozpoznać stan przejściowy.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. Dane fikcyjne LabWeb, LabWorker, LabOptional i LabStarting. Na Windows skrypt odczytuje dodatkowo pierwszych pięć usług, bez modyfikacji; na innych platformach lista obserwacji jest pusta. Nie wykonuj restartu prawdziwej usługi.

## Harmonogram

- 0–1 min — zapytaj, czy każdą zatrzymaną usługę należy uruchomić.
- 1–2 min — pokaż cztery fixtures i ExpectedRunning.
- 2–4 min — uruchom skrypt, omów decyzje None, Would restart, Wait and recheck.
- 4–5 min — oddziel rzeczywisty odczyt Get-Service od symulacji.
- 5–6 min — omów zależności, retry i ochronę przed restart storm.

## Polecenia na żywo

```powershell
./Demo.ps1
$r = ./Demo.ps1 -PassThru
$r.Simulation | Format-Table -AutoSize
$r.ObservedServices
$r.ChangesPerformed
```

Polecenia uzupełniające służą interpretacji lub dodatkowej kontroli instruktorskiej.

## Omówienie kodu

Decyzja jest obliczana wyłącznie dla czterech fikcyjnych rekordów. Running daje None; gdy ExpectedRunning=False, skrypt nie planuje reakcji; Stopped przy oczekiwanym działaniu daje Would restart; inny stan oczekiwanej usługi daje Wait and recheck. To prosta reguła demonstracyjna, nie kompletna polityka Service Control Manager. Get-Service na Windows odczytuje jedynie Name, Status i StartType pierwszych pięciu usług; nie stosujemy wobec nich reguły symulacji. ChangesPerformed=0 jest deklaracją raportu zgodną z kodem, nie niezależnym audytem systemu. Skrypt nie wywołuje Start-Service, Restart-Service ani Stop-Service.

## Pytania i odpowiedzi

**Czy Stopped zawsze oznacza awarię?** Nie, usługa może być opcjonalna lub zatrzymana celowo.

**Czy StartPending powinno wywołać natychmiastowy restart?** Nie w tej polityce; należy poczekać i ponownie sprawdzić.

**Czy można tę regułę bezpośrednio zastosować do SQL FCI?** Nie; rolą i zasobami klastra zarządza WSFC, a reakcja musi uwzględniać jego stan, zależności i procedury.

## Pułapki i plan awaryjny

Jeżeli Get-Service nie działa, nie eskaluj uprawnień automatycznie. Pokaż cztery fikcyjne przypadki z dokumentu, oznaczając odczyt rzeczywistych usług jako niewykonany. Nie zastępuj tekstu Would restart poleceniem restartującym usługę. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Projektowanie monitoringu usług oraz rozdzielenie detekcji, polityki decyzji i wykonania. Produkcyjny watchdog wymaga m.in. okien serwisowych, limitów ponowień, cooldownu, zależności i audytu.
