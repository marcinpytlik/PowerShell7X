# Demo 026 — REST API

Czas: 7 min. LD-03E — oczekuje na lokalną akceptację.

```powershell
./Demo.ps1
$r = ./Demo.ps1 -PassThru
```

Lokalny TcpListener na dynamicznym porcie IPv4 loopback i Start-ThreadJob obsługują cztery żądania. Pokaż /health (200, healthy, 42), /missing (404) i /failure (500) z SkipHttpErrorCheck oraz StatusCodeVariable, następnie 500 bez tego przełącznika i obsługę wyjątku. Omów różnicę między błędem HTTP a błędem transportu.

Nie wymaga Internetu, proxy ani instalacji modułów. Jest to minimalna fikstura HTTP, nie serwer produkcyjny. Listener i job sprzątane w finally; raport PassThru umożliwia asercje.
