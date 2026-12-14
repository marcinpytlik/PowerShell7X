# LD-03A — Acceptance Baseline & Execution Evidence

Data: 2026-12-14. Status: baseline wykonawczy zapisany; weryfikacja dokumentacji przez operatora pozostaje do wykonania.

## Punkt odniesienia

- Gałąź: feature/live-demonstrations.
- Commit zweryfikowany wykonawczo: [65eedd8](https://github.com/marcinpytlik/PowerShell7X/commit/65eedd886a302386d2e4499c90ac3d8d9f4f4957).
- Dane: [LD-02-execution-evidence.json](LD-02-execution-evidence.json), ręcznie znormalizowane wyniki przekazane przez operatora; nie są surowymi logami ani podpisanym raportem CI.
- Środowisko: Windows 11 Pro, PowerShell 7.6.11, 4 procesory logiczne, Pester 5.6.1, SqlServer 22.3.0, Microsoft.PowerShell.ThreadJob 2.2.0.

## Wyniki

| Faza | Demo | Wykonania PASS | Status |
|---|---|---:|---|
| LD-01 | Parser / katalog | 32 skrypty | PASS |
| LD-02A | 001–005 | 5 | PASS wykonania; po jednej próbie |
| LD-02B | 006–010 | 10 | PASS |
| LD-02C | 011–015 | 10 | PASS |
| LD-02D | 016–020 | 10 | PASS |
| LD-02E | 021–025 | 10 | PASS |
| LD-02F | 026–030 | 10 | PASS |
| Razem LD-02 | 30 | 55 | 0 zgłoszonych niepowodzeń w zaakceptowanych próbach |

Pierwotny błąd składni here-string w Demo 029 został naprawiony w 37fd911; 55/55 dotyczy zaakceptowanych prób, nie wszystkich historycznych uruchomień. Demo 030 zmieniono w 33862a7, dokumentację w 65eedd8. Ostatni parser: 32/32. Demo 030 wykonano w bieżącym procesie; nie przypisujemy mu natywnego exit code ani nieznanych czasów. Dane 001–005 pochodzą z wcześniejszego podsumowania fazy, nie z ponownego odczytu pełnego logu.

## Obserwacje merytoryczne

- 006: poprawny wynik i odrzucenie niepoprawnego parametru.
- 007: clean także przy Select-Object -First 1; end pominięty przy skróceniu pipeline.
- 008–010: przechwycenie błędu, finally, WhatIf, filtrowanie JSONL.
- 011: około 20,2 s sekwencyjnie i 1,61 s przy throttle 20; symulacja oczekiwania, nie test CPU.
- 012–014: wynik 42, różne PID i serializacja Start-Job względem Start-ThreadJob, kwadraty 1–6 z runspace pool.
- 015: średnio 111,22 ms array +=, 152,185 ms List, 10,65 ms natural output; dwie próby, brak podstaw do ogólnego wniosku.
- 016–020: odczyt systemu, loopback TCP/ICMP, symulacja watchdog, grupowanie zdarzeń i retencja; formatowanie 016 wymaga poprawy.
- 021–025: dodanie/modyfikacja/usunięcie plików, zgodność długości DPAPI (nie zawartości), inspekcja certyfikatów, NotSigned/Valid, wykrycie drift.
- 026–029: JSON healthy/42, raport HTML, kontrolowany exit 7, Pester 2/2 w każdej próbie.
- Kontrole nowych katalogów tymczasowych: PASS w LD-02C/D/E/F.2; Execution Policy bez zmian w LD-02E. Nie jest to pełny audyt wycieków lub zmian stanu systemu.

## SQL LAB

SQL Server 2022 CU28 Developer, 16.0.4325.4, lokalny kontener; baza PowerShell7XLiveLab ONLINE, SIMPLE, compat 160. Limit kontenera 4096 MiB, MSSQL_MEMORY_LIMIT_MB 2048, max server memory 1536 MB. SQL Authentication z PSCredential, bez sysadmin, db_owner, VIEW SERVER STATE i VIEW SERVER PERFORMANCE STATE. Dwa poprawne wykonania Demo 030, pięć widocznych baz ONLINE. Test błędnego hasła i niezaufanego certyfikatu zaliczony po ręcznym rozpoznaniu komunikatów. DMV potwierdziło encrypt_option TRUE dla sesji testowej. Wyjątek zaufania certyfikatu wyłącznie jawny, loopback; nie potwierdza tożsamości serwera. Windows Authentication i pozytywny test certyfikatu zaufanego pozostają NOT_TESTED. Nie jest to pełny audyt zdrowia SQL Server.

## Granice akceptacji

PASS oznacza wykonanie w badanym środowisku, nie pełne pokrycie semantyczne. Brak automatycznej regresji wszystkich demo, testów wieloplatformowych, pełnej kontroli zwalniania zasobów i akceptacji szkoleniowej. 001–005 wymagają drugiej próby. Nie ma merge do main. Nie publikujemy surowych logów, haseł, ścieżek użytkownika, nazw hostów ani danych certyfikatów.

## Następny krok

[Backlog LD-03](LD-03-backlog.md). LD-03A nie zmienia skryptów demonstracyjnych; dalsze zmiany wymagają regresji LD-04. Operator potwierdza commit, zakres zmian, zgodność danych JSON i parser przed zamknięciem LD-03A.

Korekta metadanych przy przygotowaniu Training Release: dokładne czasy całych wykonań 011–015 w JSON zastąpiono null, ponieważ nie udało się potwierdzić ich w źródłowym logu. Statusy wykonania zachowano. Nie są to nowe pomiary.
