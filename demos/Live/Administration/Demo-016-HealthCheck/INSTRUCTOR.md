# Demo 016 — Windows Health Check — CIM i metryki

Czas: 7 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik potrafi odczytać pięć sekcji raportu Windows, interpretować jednostki i odróżniać migawkę od trendu oraz diagnozy przyczyny awarii.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. Windows, działające lokalne CIM/WMI i dostęp do odczytu procesów. Nie potrzebujemy zdalnego hosta ani SQL Server. Na ekranie publicznym ukryj dane identyfikujące rzeczywiste środowisko.

## Harmonogram

- 0–1 min — zapytaj, czy niski poziom wolnej pamięci oznacza awarię.
- 1–2 min — pokaż Win32_OperatingSystem, ostatni rozruch i jednostki pamięci.
- 2–3 min — omów Win32_Processor i Win32_LogicalDisk z DriveType=3.
- 3–5 min — uruchom raport konsolowy i wariant PassThru.
- 5–6 min — odfiltruj dyski z małą przestrzenią i wyjaśnij working set.
- 6–7 min — omów ograniczenia migawki oraz potrzebę historii.

## Polecenia na żywo

```powershell
./Demo.ps1
$r = ./Demo.ps1 -PassThru
$r.Memory
$r.Disks | Where-Object { $null -ne $_.FreePercent -and $_.FreePercent -lt 10 }
$r.Processes | Format-Table -AutoSize
```

Polecenia uzupełniające służą interpretacji lub dodatkowej kontroli instruktorskiej.

## Omówienie kodu

Win32_OperatingSystem zwraca TotalVisibleMemorySize i FreePhysicalMemory w KiB; podzielenie przez liczbową stałą 1MB (1048576) daje GiB. UsedPercent wynika z różnicy tych liczników i nie jest bezpośrednio licznikiem pamięci prywatnej lub commit. Skrypt sprawdza poprawność liczników przed dzieleniem. Win32_Processor zwraca wiersze CPU widoczne dla CIM; LoadPercentage jest próbką providera, nie pomiarem długookresowym. Win32_LogicalDisk filtruje lokalne dyski typu fixed; Size i FreeSpace są w bajtach, a procent wolnej przestrzeni wyliczany tylko przy dostępnych danych i dodatnim rozmiarze. Nie jest to pełna inwentaryzacja wszystkich punktów montowania. Get-Process sortuje pięć największych working setów; WorkingSetMiB to pamięć rezydentna, nie wyłącznie prywatna. PassThru zwraca jeden obiekt z pięcioma sekcjami, bez tabel prezentacyjnych. Próg 10% w dodatkowym przykładzie jest ilustracyjny, nie częścią skryptu ani uniwersalnym SLA.

## Pytania i odpowiedzi

**Czy UsedPercent jest miarą presji pamięci SQL Server?** Nie; potrzebne są liczniki systemu i SQL oraz kontekst workloadu.

**Czy working set jest prywatną pamięcią procesu?** Nie, może obejmować strony współdzielone.

**Czy 10% wolnego miejsca zawsze oznacza alarm?** Nie; liczą się również wolne GiB, tempo wzrostu, autogrowth i wymagania operacyjne.

## Pułapki i plan awaryjny

Jeśli CIM zwraca błąd, sprawdź Windows i dostęp do klas osobno. Nie wyłączaj zabezpieczeń ani nie uruchamiaj automatycznie jako administrator. Przy brakującym liczniku zachowaj null, nie zastępuj go zerem. Nie pokazuj danych prywatnych jako przykładu publicznego. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Daily Health Check systemu Windows: migawka OS, RAM, CPU, dysków i procesów przed analizą SQL Server. Dla produkcji dodaj historię, progi dopasowane do wolumenów i kontrolę brakujących danych.
