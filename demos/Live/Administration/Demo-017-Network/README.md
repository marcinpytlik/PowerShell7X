# Demo 017-Network

Czas: 7 min. Status: LD-03C, oczekuje na lokalną akceptację.

## Cel

Rozpoznawanie localhost, ICMP i pozytywny/negatywny TCP.

## Uruchomienie

```powershell
./Demo.ps1
$report = ./Demo.ps1 -PassThru
$report | Get-Member
```

Domyślnie czytelny raport konsolowy. PassThru zwraca jeden obiekt raportu do dalszego przetwarzania i testów.

## Przebieg szkoleniowy

Pokaż adresy loopback i wynik ICMP, potem porównaj otwarty port i ConnectionRefused. Wyjaśnij różnicę między odrzuceniem połączenia i timeoutem.

## Bezpieczeństwo i interpretacja

Oba porty są dynamiczne i lokalne; negatywny port jest zarezerwowany przez socket bez Listen. Listener i socket są zwalniane w finally. Nie testuje DNS infrastruktury ani zdalnych firewalli. ICMP nie musi oznaczać dostępności TCP.

Nie instalujemy modułów ani nie wykonujemy zmian produkcyjnych.
