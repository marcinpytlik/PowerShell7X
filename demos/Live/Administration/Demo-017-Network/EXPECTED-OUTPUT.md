# Demo 017 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Addresses zawiera adresy zwrócone dla localhost (często 127.0.0.1 oraz ::1). ICMP zawiera Status i LatencyMs; na typowym Windows loopback Status=Success. Open: Connected=True, SocketError=null. Closed: Connected=False, SocketError=ConnectionRefused. Oba porty są dynamiczne, czasy nieujemne.

## Kryteria akceptacji i zmienność

PASS TCP: Open.Connected=True, Closed.Connected=False, Closed.SocketError=ConnectionRefused, brak nieobsłużonego błędu. Odczyt Addresses i ICMP jest częścią raportu; ich dokładne wartości nie są asercją skryptu. Osobno interpretuj ewentualny brak odpowiedzi ICMP. Nie narzucaj czasu odmowy i nie nazywaj jej timeoutem. FAIL: niezgodność scenariuszy TCP lub błąd wykonania.

## W razie błędu

Jeśli środowisko nie daje ConnectionRefused, zachowaj rzeczywisty SocketErrorCode i nie osłabiaj asercji. Jeśli ICMP nie odpowiada, omów status bez udawania sukcesu. Nie wybieraj przypadkowego portu produkcyjnego, nie wyłączaj zapory i nie powtarzaj testu na cudzym serwerze. W razie niepowodzenia pokaż kontrakt wyników. Zachowaj komunikat diagnostyczny bez prywatnych danych środowiska; nie oznaczaj niewykonanego testu jako PASS.
