# Demo 018-Watchdog

Czas: 6 min. Status: LD-03C, oczekuje na lokalną akceptację.

## Cel

Symulacja decyzji dla usług oczekiwanych i opcjonalnych.

## Uruchomienie

```powershell
./Demo.ps1
$report = ./Demo.ps1 -PassThru
$report | Get-Member
```

Domyślnie czytelny raport konsolowy. PassThru zwraca jeden obiekt raportu do dalszego przetwarzania i testów.

## Przebieg szkoleniowy

Omów cztery przypadki: Running, Stopped oczekiwana, Stopped opcjonalna i StartPending. Oddziel decyzję od wykonania. Pokaż osobną sekcję rzeczywistych usług.

## Bezpieczeństwo i interpretacja

Brak Start-Service, Restart-Service i zmian konfiguracji. Odczyt rzeczywistych usług tylko na Windows. Reguły symulacji nie są gotowym produkcyjnym mechanizmem restartów.

Nie instalujemy modułów ani nie wykonujemy zmian produkcyjnych.
