# Demo 023 — Certificates

Czas: 6 min. LD-03D: oczekuje na lokalną walidację.

```powershell
./Demo.ps1 -WarningDays 30
$r = ./Demo.ps1 -PassThru
```

Dwa magazyny Windows są raportowane osobno: CurrentUser/My i LocalMachine/Root. Klasyfikacja: Expired, NotYetValid, ExpiringSoon, ValidByDate. Cztery deterministyczne fikstury sprawdzają wszystkie klasy niezależnie od zawartości magazynów. Domyślna prezentacja pokazuje podsumowanie i maksymalnie 10 certyfikatów na magazyn, obiekt zawiera wszystkie odczytane pozycje.

Omów daty NotBefore/NotAfter oraz próg WarningDays. ValidByDate oznacza wyłącznie poprawny okres ważności, nie zaufanie, EKU, odwołanie czy poprawność łańcucha. Domyślnie nie wyświetlamy Subject ani Thumbprint; opcja IncludeIdentity jest przeznaczona do lokalnego odczytu, nie do publikowania logów. Skrypt nie modyfikuje magazynów.
