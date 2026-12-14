# Demo 016-HealthCheck

Czas: 7 min. Status: LD-03C, oczekuje na lokalną akceptację.

## Cel

Raport OS, RAM, CPU, dysków i procesów.

## Uruchomienie

```powershell
./Demo.ps1
$report = ./Demo.ps1 -PassThru
$report | Get-Member
```

Domyślnie czytelny raport konsolowy. PassThru zwraca jeden obiekt raportu do dalszego przetwarzania i testów.

## Przebieg szkoleniowy

Omów CIM i różne schematy obiektów. Pokaż pięć niezależnie formatowanych sekcji. Następnie uruchom z -PassThru i pokaż właściwości Memory oraz Disks.

## Bezpieczeństwo i interpretacja

Pamięć CIM jest raportowana w KiB, dyski w bajtach; GiB i MiB są jednostkami binarnymi. LoadPercent jest chwilową próbką. Working set nie jest pamięcią prywatną. Brak danych dysku pozostaje pustą wartością. Windows i dostęp do lokalnego CIM są wymagane.

Nie instalujemy modułów ani nie wykonujemy zmian produkcyjnych.
