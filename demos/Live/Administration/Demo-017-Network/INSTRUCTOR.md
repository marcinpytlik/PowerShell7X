# Demo 017 — Network Diagnostics — rozwiązywanie nazw, ICMP i TCP

Czas: 7 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik odróżnia rozwiązanie nazwy, odpowiedź ICMP, otwarcie TCP i stan protokołu aplikacji; potrafi rozpoznać ConnectionRefused bez utożsamiania go z timeoutem.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. Lokalny IPv4 loopback, dostęp do .NET Ping i socketów. Brak Internetu i zewnętrznych usług. Porty są przydzielane dynamicznie; nie otwieramy zapory. ICMP ma timeout 2000 ms; synchroniczny TcpClient.Connect nie ma jawnego timeoutu w tym skrypcie.

## Harmonogram

- 0–1 min — zapytaj, czy odpowiedź ping dowodzi dostępności SQL Server.
- 1–2 min — pokaż GetHostAddresses('localhost') i Ping.Send.
- 2–3 min — wyjaśnij listener oraz zarezerwowany socket bez Listen.
- 3–5 min — uruchom demo i porównaj Open oraz Closed.
- 5–6 min — omów SocketErrorCode, odmowę i timeout.
- 6–7 min — przenieś rozumowanie na diagnostykę aplikacji bez wykonywania prób na produkcji.

## Polecenia na żywo

```powershell
./Demo.ps1
$r = ./Demo.ps1 -PassThru
$r.Addresses
$r.ICMP
@($r.Open; $r.Closed) | Format-Table -AutoSize
```

Polecenia uzupełniające służą interpretacji lub dodatkowej kontroli instruktorskiej.

## Omówienie kodu

Dns.GetHostAddresses rozwiązuje localhost przez mechanizmy lokalnego systemu; nie jest testem zewnętrznego serwera DNS. Ping mierzy odpowiedź ICMP na 127.0.0.1 i zwalnia obiekt w finally. Negatywny socket ma ExclusiveAddressUse, jest związany z portem 0 (system wybiera port), ale nie nasłuchuje. Drugi socket to TcpListener na osobnym porcie loopback. Test-LabTcp mierzy czas Connect, rozpakowuje InnerException do SocketException, zapisuje SocketErrorCode i zwalnia klienta. Listener oraz negatywny socket sprzątane są w finally. Skrypt wymaga udanego otwarcia TCP i ConnectionRefused w negatywnym wariancie. Nie implementuje handshake TLS, logowania SQL ani zapytania aplikacyjnego; listener nie wykonuje Accept i nie obsługuje protokołu. Nie wymusza sukcesu ICMP ani konkretnego adresu z name resolution.

## Pytania i odpowiedzi

**Czy ping potwierdza działanie SQL?** Nie, ICMP i TCP to osobne mechanizmy.

**Czy ConnectionRefused to timeout?** Nie, odmowa i brak odpowiedzi mają inne znaczenie; sam kod nie identyfikuje wszystkich możliwych przyczyn.

**Czy otwarty port dowodzi poprawnej autoryzacji?** Nie; potrzebny jest test protokołu, TLS, uwierzytelnienia i zapytania.

**Czy loopback sprawdza router lub switch?** Nie, ruch lokalny nie dowodzi dostępności ścieżki zdalnej.

## Pułapki i plan awaryjny

Jeśli środowisko nie daje ConnectionRefused, zachowaj rzeczywisty SocketErrorCode i nie osłabiaj asercji. Jeśli ICMP nie odpowiada, omów status bez udawania sukcesu. Nie wybieraj przypadkowego portu produkcyjnego, nie wyłączaj zapory i nie powtarzaj testu na cudzym serwerze. W razie niepowodzenia pokaż kontrakt wyników. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Warstwowa diagnostyka incydentu DBA: nazwa, trasa z właściwego klienta, TCP, TLS, uwierzytelnienie i zapytanie. Do diagnozy zdalnej potrzebne są osobne, autoryzowane pomiary z właściwych punktów sieci.
