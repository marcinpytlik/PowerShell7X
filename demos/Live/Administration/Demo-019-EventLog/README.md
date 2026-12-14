# Demo 019-EventLog

Czas: 7 min. Status: LD-03C, oczekuje na lokalną akceptację.

## Cel

Analiza ograniczonej próbki dziennika System według ProviderName + EventId i poziomu.

## Uruchomienie

```powershell
./Demo.ps1
$report = ./Demo.ps1 -PassThru
$report | Get-Member
```

Domyślnie czytelny raport konsolowy. PassThru zwraca jeden obiekt raportu do dalszego przetwarzania i testów.

## Przebieg szkoleniowy

Pokaż okno czasowe, limit próbki, TOP 10 grup oraz rozkład poziomów. Porównaj znaczenie ID w różnych providerach. Uruchom opcjonalnie -Hours 1 -MaxEvents 20.

## Bezpieczeństwo i interpretacja

Windows i dostęp do dziennika System wymagane. Domyślnie 24 godziny i maksymalnie 200 najnowszych dopasowanych zdarzeń. LimitReached nie dowodzi istnienia dodatkowych wpisów; ostrzega o możliwym obcięciu próbki. Brak zdarzeń jest poprawnym wynikiem. Nie odczytujemy treści Message ani nie zmieniamy logów.

Nie instalujemy modułów ani nie wykonujemy zmian produkcyjnych.
