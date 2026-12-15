# Demo 034 — scenariusz prowadzącego

7 minut. Cel: Historia pięciu pomiarów, wykrycie trendu, rezerwa bezpieczeństwa.

## Harmonogram

- 0–1 min: przedstaw problem i zapytaj uczestników o pierwszą hipotezę.
- 1–3 min: pokaż dane wejściowe i mechanizm: Oblicz średni spadek wolnej przestrzeni w GiB/dzień; brak dodatniego trendu oznacza brak prognozy, nie nieskończoną pojemność.
- 3–5 min: uruchom skrypt z README; porównaj wynik z EXPECTED-OUTPUT.md.
- 5–6 min: wyjaśnij ograniczenia i różnicę między dowodem a hipotezą.
- 6–7 min: pytanie kontrolne: Czy trend liniowy przewidzi nagły autogrowth? Nie.

## Interpretacja

450 GiB wolne, 25 GiB/dzień, 18 dni do zera, 14 do rezerwy 100 GiB. PASS oznacza spełnienie asercji tej fikstury, nie pełną poprawność narzędzia produkcyjnego. Nie deklaruj diagnozy rzeczywistego incydentu na podstawie symulacji.

## Opcjonalny odczyt lokalny

```powershell
Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | Select-Object DeviceID,@{n='FreeGiB';e={[math]::Round($_.FreeSpace/1GB,2)}}
```

Pojedynczy odczyt nie jest prognozą. Do obliczenia rzeczywistego trendu wymagane są pomiary z co najmniej dwóch różnych chwil, najlepiej historia obejmująca cykl pracy systemu. Dane demonstracji są fikcyjne.

## Plan awaryjny

W razie błędu pokaż oczekiwany wynik jako przykład, nie jako wynik uruchomienia. Nie obchodź zabezpieczeń i nie modyfikuj produkcji. Przy adaptacji dodaj walidację, limity, obsługę błędów i politykę dostępu.
