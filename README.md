# PowerShell 7X — Modern Enterprise Administration & Automation

Autorski projekt szkoleniowy SQLManiak. Punktem odniesienia jest AZ-040; nie jest to oficjalny kurs Microsoft ani zamiennik licencjonowanych materiałów MOC.

## Jak czytać repozytorium

1. [ROADMAP](ROADMAP.md) — etapy i bramki akceptacji.
2. [Architektura](docs/architecture/README.md) — podział materiałów i środowisk.
3. [Decyzje](docs/decisions/ADR-0001-baseline.md) — baseline technologiczny i dostęp.
4. [Phase 00](docs/phases/PHASE-00.md) — zakres fundamentu.
5. [Akceptacja](docs/acceptance/PHASE-00.md) — sposób weryfikacji.
6. [Źródła](THIRD-PARTY-NOTICES.md) — pochodzenie materiałów.

## Wymagania planowane

PowerShell 7.6.x, Git, VS Code z rozszerzeniem PowerShell. Windows PowerShell 5.1 tylko do scenariuszy zgodności. Docelowo Windows 11, Windows Server 2025 i Linux; AD, Azure i Microsoft 365 tylko w dedykowanych środowiskach laboratoryjnych. Konkretne wersje modułów i macierz zgodności zostaną zatwierdzone po audycie.

## Walidacja fundamentu

```powershell
pwsh -NoProfile -File ./scripts/Test-Phase00.ps1
```

Skrypt nie instaluje pakietów, nie łączy się z chmurą ani nie zmienia konfiguracji systemu. Na etapie Phase 00 nie ma jeszcze gotowych laboratoriów ani modułu produkcyjnego.

Materiały publiczne są rozdzielone od planowanych materiałów z ograniczonym dostępem: odpowiedzi, prywatne notatki i klucze ocen nie trafią do publicznego repozytorium.


## Toolkit — SQLManiak.SPN.Audit

[Moduł audytu SPN](toolkit/SQLManiak.SPN.Audit/README.md) (Phase 06, z powiązaniem do Phase 07/09): read-only AD, dowody infrastrukturalne, klasyfikacja i raporty. [Laboratorium PBIRS](toolkit/SQLManiak.SPN.Audit/docs/TRAINING-LAB.md) oraz [runbook DBA](toolkit/SQLManiak.SPN.Audit/docs/PBIRS-RUNBOOK.md). Zobacz bramki akceptacyjne modułu; wydanie produkcyjne nie jest automatycznie zatwierdzone.

## Toolkit — SQLManiak.Windows.UpdateAudit

[Moduł audytu aktualizacji Windows](toolkit/SQLManiak.Windows.UpdateAudit/README.md) (WU-01 Preview): odczyt OS/QFE, opcjonalne lokalne DISM/WUA History, JSON/CSV, jawny status dostawców. Offline i pozytywny lokalny odczyt potwierdzone; zdalny CIM i integracja Windows Server/FCI pozostają do weryfikacji. [Bramka WU-01](toolkit/SQLManiak.Windows.UpdateAudit/docs/WU-01-ACCEPTANCE.md).

## Toolkit — SQLManiak.Cluster.UpdatePlanner

[Moduł przygotowania okien aktualizacji WSFC](toolkit/SQLManiak.Cluster.UpdatePlanner/README.md) (Phase 08, CUP-01 Preview): odczyt właścicieli ról SQL FCI, piątkowe i niedzielne propozycje, blokada przy niepewności. Nie wykonuje zmian na klastrze. [Akceptacja CUP-01](toolkit/SQLManiak.Cluster.UpdatePlanner/docs/CUP-01-ACCEPTANCE.md).

## Toolkit — SQLManiak.SQLServer.UpdateAudit

[Moduł audytu aktualizacji SQL Server](toolkit/SQLManiak.SQLServer.UpdateAudit/README.md) (Phase 09 Preview): dowody działającego silnika, lokalnego rejestru SQL/OLAP, deklarowane FCI, jawna polityka dokładnych buildów, snapshoty i raporty. [Akceptacja offline](toolkit/SQLManiak.SQLServer.UpdateAudit/docs/SQLU-ACCEPTANCE.md); live integration odrębna.

### SQLManiak.SQLServer.HealthCheck (Phase 10)

[Pre/Post Maintenance Validation](toolkit/SQLManiak.SQLServer.HealthCheck/README.md) — read-only SQL evidence, offline comparisons and reports; live integration pending.

### SQLManiak.IBMMQ (IBMMQ-00/01 Preview)

[IBM MQ client discovery & PowerShell 7.6](toolkit/SQLManiak.IBMMQ/README.md) — odczyt metadanych i jawny probe zatwierdzonej biblioteki .NET; bez połączenia MQ. [Roadmap i bramki](toolkit/SQLManiak.IBMMQ/docs/IBMMQ-ROADMAP.md).
