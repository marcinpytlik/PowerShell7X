# ADR-0001 — Baseline i dostęp

Status: przyjęta roboczo w Phase 00; do weryfikacji w Phase 01.

- PowerShell 7.6.x jako główne środowisko, 5.1 jako jawnie oznaczona warstwa legacy.
- Windows 11 / Windows Server 2025 / Linux jako cele laboratoryjne.
- VS Code, Git, Pester, PSScriptAnalyzer; konkretne wersje zależności po audycie.
- Publiczne repozytorium bez odpowiedzi zastrzeżonych dla instruktora.
- Standard 11 modułów AZ-040 plus rozszerzenia autorskie; dodatkowe moduły nie mieszczą się automatycznie w standardowych pięciu dniach.

Konsekwencje: konieczna macierz zgodności i testy w rzeczywistych systemach. Nie deklarujemy zgodności wszystkich modułów z PowerShell 7.
