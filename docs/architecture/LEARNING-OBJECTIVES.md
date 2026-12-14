# Cele dydaktyczne PowerShell7X

Poziom 02A: jeden mierzalny cel nadrzędny i proponowany dowód osiągnięcia dla każdego modułu. Szczegółowe cele lekcji, czas, demo, lab i ocena w 02B–02D. Dowody są planowane, nie wykonane.

## M01 — Fundamenty PowerShell

**M01-LO01:** Rozpoznaje host i wersję, odkrywa polecenia i pomoc, odczytuje właściwości obiektów i zapisuje bezpieczny wynik.

**Dowód osiągnięcia:** Raport hosta i filtrowany wynik z danych syntetycznych; Windows event log tylko w profilu Windows.

Pochodzenie: M01, pary 01.

## M02 — Administracja lokalna i katalogowa

**M02-LO01:** Inwentaryzuje system i sieć; planuje ograniczoną zmianę konfiguracji AD, DNS lub IIS z możliwością wycofania.

**Dowód osiągnięcia:** Raport i zatwierdzona zmiana w izolowanej VM/OU; potwierdzony rollback.

Pochodzenie: M02, pary 02.

## M03 — Potok i przetwarzanie obiektów

**M03-LO01:** Filtruje, sortuje, grupuje, wybiera i eksportuje obiekty; zastępuje ewaluację tekstu jawnym kodem.

**Dowód osiągnięcia:** Raport CSV/JSON z fixtures; Windows DHCP/AD/firewall jako odrębne rozszerzenia ćwiczenia.

Pochodzenie: M03, pary 03A, 03B.

## M04 — Providery i PSDrive

**M04-LO01:** Używa ścieżek i providerów bez założenia ich dostępności na każdym systemie.

**Dowód osiągnięcia:** Operacja na tymczasowym filesystem z cleanup; rejestr/AD/SMB wyłącznie w Windows.

Pochodzenie: M04, pary 04.

## M05 — CIM i migracja WMI

**M05-LO01:** Porównuje WMI legacy i CIM, odczytuje właściwości, analizuje wynik metod i granice zdalnej sesji.

**Dowód osiągnięcia:** Inwentaryzacja Win32 i bezpieczny test CIM w dedykowanej VM; bez restartu produkcji.

Pochodzenie: M05, pary 05.

## M06 — Zmienne, typy i kolekcje

**M06-LO01:** Przetwarza typowane kolekcje, waliduje dane wejściowe i odróżnia przybliżony LastLogonDate od precyzyjnego logowania.

**Dowód osiągnięcia:** Raport syntetycznych użytkowników; zmiana AD tylko w dedykowanym OU.

Pochodzenie: M06, pary 06.

## M07 — Skrypty i automatyzacja

**M07-LO01:** Buduje parametryzowany skrypt z walidacją i obsługą błędów; projektuje bezpieczny podpis i kontrolowane zmiany.

**Dowód osiągnięcia:** Skrypt CSV z dry-run i cleanup; podpis/polityka Windows jako osobny scenariusz.

Pochodzenie: M07, pary 07.

## M08 — Remoting i granice tożsamości

**M08-LO01:** Rozróżnia transport, endpoint, uwierzytelnienie i double hop; ogranicza zakres zdalnego działania.

**Dowód osiągnięcia:** Zatwierdzona sesja do labu, dowód tożsamości i cleanup; SSH jako odrębna alternatywa.

Pochodzenie: M08, pary 08.

## M09 — Azure PowerShell

**M09-LO01:** Weryfikuje tenant/subscription i zakres zasobów; planuje operację VM/dysku oraz kontrolowany cleanup.

**Dowód osiągnięcia:** Offline plan oraz opcjonalny zatwierdzony test w dedykowanym Azure labie.

Pochodzenie: M09, pary 09.

## M10 — Microsoft 365 i Microsoft Graph

**M10-LO01:** Rozróżnia Graph, EXO, SPO i Teams; dobiera zadaniowe uprawnienia oraz identyfikatory tenantów.

**Dowód osiągnięcia:** Offline plan autoryzacji oraz opcjonalny test w zatwierdzonym tenancie.

Pochodzenie: M10, pary 10.

## M11 — Jobs i harmonogramy

**M11-LO01:** Uruchamia i odbiera wynik zadania, kontroluje lifecycle i cleanup; rozróżnia jobs i harmonogram systemowy.

**Dowód osiągnięcia:** Lokalny Start-Job z cleanup; Task Scheduler tylko Windows; legacy PSScheduledJob jawnie oznaczony.

Pochodzenie: M11, pary 11.

## M12 — Advanced Functions

**M12-LO01:** Projektuje funkcję zaawansowaną z kontraktem parametrów i ShouldProcess.

**Dowód osiągnięcia:** Funkcja z testem dry-run i walidacji.

Pochodzenie: autorskie rozszerzenie.

## M13 — Moduły i dystrybucja

**M13-LO01:** Dzieli kod na moduł publiczny/prywatny, tworzy manifest i kontroluje zależności.

**Dowód osiągnięcia:** Import lokalnego modułu i kontrola eksportów.

Pochodzenie: autorskie rozszerzenie.

## M14 — Błędy, retry i obserwowalność

**M14-LO01:** Rozróżnia błędy kończące i niekończące; stosuje ograniczony retry i bezpieczne logowanie.

**Dowód osiągnięcia:** Symulacja błędu przejściowego i trwałego bez sieci.

Pochodzenie: autorskie rozszerzenie.

## M15 — Pester i testowanie

**M15-LO01:** Tworzy testy kontraktu, przypadki negatywne i izoluje efekty uboczne.

**Dowód osiągnięcia:** Zestaw testów modułu z fixtures i mockami.

Pochodzenie: autorskie rozszerzenie.

## M16 — PSScriptAnalyzer i jakość

**M16-LO01:** Analizuje kod, uzasadnia wyjątki i odróżnia statyczną jakość od bezpieczeństwa runtime.

**Dowód osiągnięcia:** Raport analizatora i poprawka reguł.

Pochodzenie: autorskie rozszerzenie.

## M17 — Sekrety i bezpieczeństwo

**M17-LO01:** Projektuje granice dostępu do sekretów, najmniejsze uprawnienia i bezpieczne logowanie.

**Dowód osiągnięcia:** Praca na syntetycznym sekrecie, test odmowy i cleanup; bez prawdziwych poświadczeń.

Pochodzenie: autorskie rozszerzenie.

## M18 — REST API i Graph

**M18-LO01:** Obsługuje odpowiedzi HTTP, paginację, limity i błędy; rozróżnia mock od autoryzowanego API.

**Dowód osiągnięcia:** Test lokalnych odpowiedzi HTTP; Graph live wyłącznie w zatwierdzonym tracku M365.

Pochodzenie: autorskie rozszerzenie.

## M19 — Git i CI/CD

**M19-LO01:** Tworzy kontrolowany przepływ zmian i bramki jakości bez sekretów w repozytorium.

**Dowód osiągnięcia:** Lokalna gałąź, testy i projekt workflow.

Pochodzenie: autorskie rozszerzenie.

## M20 — SQL Server Automation

**M20-LO01:** Inwentaryzuje SQL Server i projektuje bezpieczne operacje DBA z ograniczonymi uprawnieniami.

**Dowód osiągnięcia:** Odczyt metadanych w izolowanym SQL Server Developer; mutacje tylko po osobnej akceptacji.

Pochodzenie: autorskie rozszerzenie.
