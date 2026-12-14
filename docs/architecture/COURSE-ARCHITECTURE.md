# PowerShell7X — architektura kursu

Status: DESIGN_CANDIDATE. Autorskie szkolenie, AZ-040 jako źródło odniesienia, nie oficjalny kurs Microsoft. Baseline Phase 01: 15e2500950d6e840e8b7bc496e9f71a724ae16ac.

## Odbiorcy i wymagania

Administratorzy Windows, inżynierowie automatyzacji, administratorzy infrastruktury i DBA. Podstawowa administracja OS, terminal, sieci i tożsamość; wcześniejsze programowanie nie jest warunkiem wejścia. PowerShell 7.6.x jako główny host, 5.1 tylko jawne scenariusze legacy; Windows 11 / Server 2025 / Linux jako cele. Konkretne wersje i gotowość środowisk w Phase 05.

## Proponowany model kursu

Standard: pięć dni po 360 minut netto (30 godzin zegarowych dydaktyki, przerwy poza budżetem). M01–M11: pełne cele Windows wymagają LAB-WINDOWS; LAB-CORE daje częściową ścieżkę przenośną. M09/M10 domyślnie projekt i fixtures offline, bez twierdzenia o walidacji live; pełne operacje chmurowe tylko w niezależnie zatwierdzonych trackach. M12–M20 jako rozszerzenia poza budżetem standardu, czas i szczegółowy rozkład w 02B. 705 minut źródłowych laboratoriów nie jest czasem kursu. Model jest propozycją do akceptacji, nie zobowiązaniem handlowym.

## Mapa modułów

| Moduł | Temat | Track | Pary źródłowe | Zależności |
|---|---|---|---|---|
| M01 | Fundamenty PowerShell | CORE | 01 | — |
| M02 | Administracja lokalna i katalogowa | WINDOWS | 02 | M01 |
| M03 | Potok i przetwarzanie obiektów | CORE | 03A, 03B | M01 |
| M04 | Providery i PSDrive | CORE | 04 | M01, M03 |
| M05 | CIM i migracja WMI | WINDOWS | 05 | M01, M03 |
| M06 | Zmienne, typy i kolekcje | CORE | 06 | M03 |
| M07 | Skrypty i automatyzacja | CORE | 07 | M04, M06 |
| M08 | Remoting i granice tożsamości | WINDOWS | 08 | M05, M07 |
| M09 | Azure PowerShell | AZURE | 09 | M07 |
| M10 | Microsoft 365 i Microsoft Graph | M365 | 10 | M07 |
| M11 | Jobs i harmonogramy | CORE | 11 | M07 |
| M12 | Advanced Functions | EXTENSION | autorski | M07 |
| M13 | Moduły i dystrybucja | EXTENSION | autorski | M12 |
| M14 | Błędy, retry i obserwowalność | EXTENSION | autorski | M12 |
| M15 | Pester i testowanie | EXTENSION | autorski | M13, M14 |
| M16 | PSScriptAnalyzer i jakość | EXTENSION | autorski | M13 |
| M17 | Sekrety i bezpieczeństwo | EXTENSION | autorski | M07, M12 |
| M18 | REST API i Graph | EXTENSION | autorski | M14, M17 |
| M19 | Git i CI/CD | EXTENSION | autorski | M15, M16 |
| M20 | SQL Server Automation | SQL | autorski | M13, M17 |

## Granice wykonania

Publiczne materiały uczestnika i wskazówki organizacyjne; prywatne odpowiedzi, notatki instruktora i klucze ocen poza repozytorium. Żadnych produkcyjnych danych, sekretów ani rzeczywistych operacji bez izolacji, preflight, zgody i cleanup. Wszystkie 98 rekordów, 14 pakietów, 111 powiązań oraz siedem otwartych wymagań zachowane w modelu/źródłach. REV01/REV03 pozostają OPEN: 02B/02C wybierają konkretne polecenia i konteksty, 02E weryfikuje rozliczenie; brak automatycznej promocji do PASS. Brak nowej walidacji runtime.
