# LD-03G.1 — Environment Preflight

Preflight jest osobnym skryptem inwentaryzacyjnym. Nie uruchamia demonstracji ani połączeń SQL, nie instaluje modułów i nie zmienia konfiguracji systemu. Get-Command może automatycznie załadować dostępny moduł do bieżącej sesji. Jedyny jawny zapis to własny unikalny plik testowy w katalogu tymczasowym, usuwany po próbie odczytu/zapisu.

## Uruchomienie

Z katalogu głównego repozytorium:

```powershell
pwsh -NoProfile -File ./demos/Live/Test-DemoEnvironment.ps1
$r = ./demos/Live/Test-DemoEnvironment.ps1 -PassThru
$r.Checks
$r.Demos | Where-Object Status -ne 'READY'
$r.Summary
```

Dla wcześniej zatwierdzonego izolowanego LAB:

```powershell
$r = ./demos/Live/Test-DemoEnvironment.ps1 -SqlInstance 'tcp:127.0.0.1,15441' -ApproveSqlLab -PassThru
$r.Demos | Where-Object Id -eq '030'
```

ApproveSqlLab jest deklaracją instruktora, nie technicznym dowodem zatwierdzenia endpointu. Nie podawaj poświadczeń. Wartość endpointu nie jest zwracana w raporcie. Zmienna środowiskowa nie zastępuje jawnej deklaracji. Demo 030 pozostaje REVIEW, jeśli nie jest BLOCKED; żadna deklaracja nie powoduje połączenia ani nie potwierdza TLS.

## Statusy

| Status | Znaczenie |
|---|---|
| READY | Wykryte wymagania podstawowe są spełnione; nie jest to dowód wykonania |
| BLOCKED | Brakuje co najmniej jednego podstawowego wymagania |
| REVIEW | Wymagana odrębna kontrola instruktora przed wykonaniem |

Missing, Review i Optional to tablice komunikatów. Brak opcjonalnego narzędzia nie blokuje demo. Summary sumuje wszystkie 30 pozycji.

## Macierz wymagań

| Demo | Kontrola |
|---|---|
| 001 | Opcjonalny Windows PowerShell |
| 009,010,020,021,022,024,027,029 | Próba zapisu/odczytu w temp |
| 012,013 | Start-Job i obecność pliku pwsh |
| 013,026 | Start-ThreadJob |
| 016 | Windows, Get-CimInstance |
| 018 | Get-Service na Windows |
| 019 | Windows, Get-WinEvent |
| 022 | Windows |
| 023 | Windows, Certificate provider |
| 024 | Windows, polecenia Authenticode; podpis opcjonalny |
| 027 | Podgląd przeglądarkowy opcjonalny, nie testowany |
| 028 | Plik pwsh; opcjonalnie Git i Docker |
| 029 | Pester >= 5 widoczny na liście modułów |
| 030 | Moduł SqlServer, metadane parametrów Invoke-Sqlcmd, deklaracja LAB, dalsza ręczna kontrola |

Wszystkie pozycje wymagają kompletu czterech plików demonstracji. PowerShell >= 7.6 jest wymuszany przez #Requires. Wersje modułów oznaczają najwyższe znalezione wersje, nie gwarantują wersji rzeczywiście załadowanej. Wykrycie poleceń nie dowodzi ich poprawnego wykonania ani dostępu do CIM, Event Log, magazynu certyfikatów lub usług. Nie testujemy loopback, dostępności GUI, daemon Docker, podpisywania, logowania SQL ani szyfrowania. InteractiveHint nie jest dowodem działania przeglądarki. Próba temp sprawdza plik, nie wszystkie operacje katalogowe.

## Granice fazy

LD-03G.1 nie zmienia Invoke-Demo.ps1, Test-Demos.ps1, catalog.json ani Demo.ps1. Integracja runnera i egzekwowanie bramek są zadaniami kolejnych faz. Raport nie jest audytem bezpieczeństwa, a READY nie zastępuje próby wykonawczej. Brak zależności jest raportowany, a nie automatycznie naprawiany. Błąd cleanup próby temp kończy skrypt wyjątkiem.
