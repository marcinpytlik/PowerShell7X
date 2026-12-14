# LD-03H — Training Tracks

Czasy z katalogu oznaczają prezentację z omówieniem, nie czas wykonania. Wszystkie demonstracje uruchamiaj na zatwierdzonym LAB. Wykonuj pojedynczo podczas zajęć; grupy służą głównie regresji. Przed każdą prezentacją otwórz INSTRUCTOR.md i EXPECTED-OUTPUT.md.

## Pełna ścieżka

| Blok | Id | Minuty |
|---|---|---:|
| Fundamenty i język | 001–005 | 29 |
| Profesjonalne skrypty | 006–010 | 34 |
| Wydajność i współbieżność | 011–015 | 33 |
| Administracja Windows | 016–020 | 33 |
| Bezpieczeństwo | 021–025 | 33 |
| Integracja i DevOps | 026–030 | 34 |
| Razem | 001–030 | 196 |

## Fundamenty i język

| Demo | Min | Cel | Materiały |
|---|---:|---|---|
| 001 Runtime | 5 | Porównaj edycję, runtime i platformę; opcjonalnie uruchom Windows PowerShell 5.1. | [Instruktor](Language/Demo-001-Runtime/INSTRUCTOR.md) · [Wynik](Language/Demo-001-Runtime/EXPECTED-OUTPUT.md) |
| 002 Objects | 6 | Pokaż różnicę między obiektem a tekstem; przejdź od inspekcji do projekcji. | [Instruktor](Language/Demo-002-Objects/INSTRUCTOR.md) · [Wynik](Language/Demo-002-Objects/EXPECTED-OUTPUT.md) |
| 003 Operators | 5 | Porównaj null, pusty tekst i warunki; pokaż operator łańcuchowy. | [Instruktor](Language/Demo-003-Operators/INSTRUCTOR.md) · [Wynik](Language/Demo-003-Operators/EXPECTED-OUTPUT.md) |
| 004 PipelinePerformance | 7 | Porównaj trzy techniki filtrowania tych samych danych; powtórz pomiar. | [Instruktor](Language/Demo-004-PipelinePerformance/INSTRUCTOR.md) · [Wynik](Language/Demo-004-PipelinePerformance/EXPECTED-OUTPUT.md) |
| 005 DotNet | 6 | Użyj klas .NET do haszowania, kodowania oraz pomiaru czasu. | [Instruktor](Language/Demo-005-DotNet/INSTRUCTOR.md) · [Wynik](Language/Demo-005-DotNet/EXPECTED-OUTPUT.md) |

## Profesjonalne skrypty

| Demo | Min | Cel | Materiały |
|---|---:|---|---|
| 006 AdvancedFunction | 7 | Zademonstruj walidację, parametry i wynik obiektowy. | [Instruktor](ProfessionalScripting/Demo-006-AdvancedFunction/INSTRUCTOR.md) · [Wynik](ProfessionalScripting/Demo-006-AdvancedFunction/EXPECTED-OUTPUT.md) |
| 007 PipelineFunction | 7 | Prześledź begin/process/end/clean oraz sprzątanie przy przerwaniu pipeline. | [Instruktor](ProfessionalScripting/Demo-007-PipelineFunction/INSTRUCTOR.md) · [Wynik](ProfessionalScripting/Demo-007-PipelineFunction/EXPECTED-OUTPUT.md) |
| 008 Errors | 7 | Porównaj błąd nieterminujący i terminujący; pokaż finally. | [Instruktor](ProfessionalScripting/Demo-008-Errors/INSTRUCTOR.md) · [Wynik](ProfessionalScripting/Demo-008-Errors/EXPECTED-OUTPUT.md) |
| 009 ShouldProcess | 6 | Najpierw symuluj usunięcie pliku testowego, potem wykonaj i zweryfikuj. | [Instruktor](ProfessionalScripting/Demo-009-ShouldProcess/INSTRUCTOR.md) · [Wynik](ProfessionalScripting/Demo-009-ShouldProcess/EXPECTED-OUTPUT.md) |
| 010 Logging | 7 | Zapisz zdarzenia JSON Lines i odczytaj tylko błędy. | [Instruktor](ProfessionalScripting/Demo-010-Logging/INSTRUCTOR.md) · [Wynik](ProfessionalScripting/Demo-010-Logging/EXPECTED-OUTPUT.md) |

## Wydajność i współbieżność

| Demo | Min | Cel | Materiały |
|---|---:|---|---|
| 011 Parallel | 7 | Porównaj 20 operacji I/O z limitami współbieżności 2, 5, 10, 20. | [Instruktor](Performance/Demo-011-Parallel/INSTRUCTOR.md) · [Wynik](Performance/Demo-011-Parallel/EXPECTED-OUTPUT.md) |
| 012 Jobs | 6 | Uruchom zadanie w innym procesie, odbierz wynik i usuń job. | [Instruktor](Performance/Demo-012-Jobs/INSTRUCTOR.md) · [Wynik](Performance/Demo-012-Jobs/EXPECTED-OUTPUT.md) |
| 013 ThreadJobs | 7 | Porównaj proces, typ obiektu i narzut Start-Job oraz Start-ThreadJob. | [Instruktor](Performance/Demo-013-ThreadJobs/INSTRUCTOR.md) · [Wynik](Performance/Demo-013-ThreadJobs/EXPECTED-OUTPUT.md) |
| 014 RunspacePool | 7 | Pokaż ograniczoną pulę runspace i jawne zwalnianie zasobów. | [Instruktor](Performance/Demo-014-RunspacePool/INSTRUCTOR.md) · [Wynik](Performance/Demo-014-RunspacePool/EXPECTED-OUTPUT.md) |
| 015 ArrayGrowth | 6 | Zmierz koszt kopiowania tablicy i porównaj z List oraz naturalnym outputem. | [Instruktor](Performance/Demo-015-ArrayGrowth/INSTRUCTOR.md) · [Wynik](Performance/Demo-015-ArrayGrowth/EXPECTED-OUTPUT.md) |

## Administracja Windows

| Demo | Min | Cel | Materiały |
|---|---:|---|---|
| 016 HealthCheck | 7 | Odczytaj podstawowe metryki Windows i zaprezentuj raport procesów i dysków. | [Instruktor](Administration/Demo-016-HealthCheck/INSTRUCTOR.md) · [Wynik](Administration/Demo-016-HealthCheck/EXPECTED-OUTPUT.md) |
| 017 Network | 7 | Porównaj DNS, ICMP i TCP na loopback; pokaż otwarty port bez internetu. | [Instruktor](Administration/Demo-017-Network/INSTRUCTOR.md) · [Wynik](Administration/Demo-017-Network/EXPECTED-OUTPUT.md) |
| 018 Watchdog | 6 | Symuluj awarię usługi i decyzję o reakcji bez restartowania prawdziwych usług. | [Instruktor](Administration/Demo-018-Watchdog/INSTRUCTOR.md) · [Wynik](Administration/Demo-018-Watchdog/EXPECTED-OUTPUT.md) |
| 019 EventLog | 7 | Filtruj lokalny dziennik System po czasie i grupuj zdarzenia. | [Instruktor](Administration/Demo-019-EventLog/INSTRUCTOR.md) · [Wynik](Administration/Demo-019-EventLog/EXPECTED-OUTPUT.md) |
| 020 Retention | 6 | Utwórz dwa pliki testowe, ustaw wiek i usuń wyłącznie stary plik po symulacji. | [Instruktor](Administration/Demo-020-Retention/INSTRUCTOR.md) · [Wynik](Administration/Demo-020-Retention/EXPECTED-OUTPUT.md) |

## Bezpieczeństwo

| Demo | Min | Cel | Materiały |
|---|---:|---|---|
| 021 Integrity | 6 | Wykryj dodanie, modyfikację i usunięcie plików na podstawie SHA256. | [Instruktor](Security/Demo-021-Integrity/INSTRUCTOR.md) · [Wynik](Security/Demo-021-Integrity/EXPECTED-OUTPUT.md) |
| 022 Secrets | 7 | Pokaż szyfrowanie DPAPI na Windows przy użyciu fikcyjnego sekretu; nie ujawniaj tekstu jawnego. | [Instruktor](Security/Demo-022-Secrets/INSTRUCTOR.md) · [Wynik](Security/Demo-022-Secrets/EXPECTED-OUTPUT.md) |
| 023 Certificates | 6 | Odczytaj magazyn certyfikatów Windows i sprawdź terminy ważności. | [Instruktor](Security/Demo-023-Certificates/INSTRUCTOR.md) · [Wynik](Security/Demo-023-Certificates/EXPECTED-OUTPUT.md) |
| 024 Signing | 7 | Sprawdź podpis pliku systemowego i pliku bez podpisu; opcjonalny podpis wymaga certyfikatu testowego. | [Instruktor](Security/Demo-024-Signing/INSTRUCTOR.md) · [Wynik](Security/Demo-024-Signing/EXPECTED-OUTPUT.md) |
| 025 Drift | 7 | Porównaj baseline konfiguracji z bieżącym stanem i wskaż zmianę. | [Instruktor](Security/Demo-025-Drift/INSTRUCTOR.md) · [Wynik](Security/Demo-025-Drift/EXPECTED-OUTPUT.md) |

## Integracja i DevOps

| Demo | Min | Cel | Materiały |
|---|---:|---|---|
| 026 Rest | 7 | Uruchom lokalny serwer HTTP zwracający JSON; pokaż deserializację i status HTTP. | [Instruktor](Integration/Demo-026-Rest/INSTRUCTOR.md) · [Wynik](Integration/Demo-026-Rest/EXPECTED-OUTPUT.md) |
| 027 Html | 7 | Wygeneruj raport HTML procesów i pokaż jego lokalny podgląd tekstowy. | [Instruktor](Integration/Demo-027-Html/INSTRUCTOR.md) · [Wynik](Integration/Demo-027-Html/EXPECTED-OUTPUT.md) |
| 028 Native | 6 | Pokaż kod wyjścia procesu potomnego i integrację błędu z try/catch. | [Instruktor](Integration/Demo-028-Native/INSTRUCTOR.md) · [Wynik](Integration/Demo-028-Native/EXPECTED-OUTPUT.md) |
| 029 Pester | 7 | Wykonaj testy funkcji na danych poprawnych i błędnych, bez instalowania modułu. | [Instruktor](Integration/Demo-029-Pester/INSTRUCTOR.md) · [Wynik](Integration/Demo-029-Pester/EXPECTED-OUTPUT.md) |
| 030 SqlHealth | 7 | Połącz się tylko z jawnie podaną instancją laboratoryjną i odczytaj wersję oraz stan baz. | [Instruktor](Integration/Demo-030-SqlHealth/INSTRUCTOR.md) · [Wynik](Integration/Demo-030-SqlHealth/EXPECTED-OUTPUT.md) |

## Skrócone warianty (alternatywne)

| Wariant | Kolejność Id | Demo min | Rezerwa min |
|---|---|---:|---:|
| 90 minut — przegląd praktyczny | 001, 002, 006, 008, 009, 011, 013, 016, 017, 021, 026, 029 | 79 | 11 |
| 120 minut — administrator | 001, 006, 008, 009, 010, 011, 013, 016, 017, 018, 019, 020, 021, 022, 023, 025 | 105 | 15 |
| 90 minut — integracje i DevOps | 006, 007, 008, 010, 011, 021, 024, 026, 027, 028, 029, 030 | 82 | 8 |

Rezerwa obejmuje pytania i przejścia, nie długie przerwy. Jeśli brak LAB SQL, zastąp 030 przez 025 (7 min); nie używaj produkcji. Przy braku GUI wykonaj 027 standardowo. Przy braku certyfikatu testowego wykonaj 024 standardowo. Warianty nie są harmonogramem uzgodnionym z klientem; wybierz odpowiedni do czasu i grupy. [Quick Start](QUICK-START.md).
