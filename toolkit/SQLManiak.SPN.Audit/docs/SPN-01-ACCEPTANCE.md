# SPN-01 — Acceptance

Baseline: main ac0a24ccc9c7ec13edb46df1a55c6a09fb79bb59.
Status: VERIFIED — 2026-12-15 (fundament; test offline na Windows).

| Bramka | Dowód / status |
|---|---|
| Manifest, jawne eksporty i kontrakt | PASS — manifest i eksport publiczny |
| Parser, w tym port/instancja/trzeci segment | PASS — 19 syntetycznych fixtures |
| Zachowanie wejścia, kolejności, null i typu portu | PASS — Test-SPN01.ps1 i pipeline |
| Brak zapisu AD i połączeń w rdzeniu | Przegląd źródła; parser bez adapterów sieciowych |
| PowerShell 7.6 | PASS — 7.6.11 Core, Win32NT, Windows 10.0.26300 |
| Testy integracyjne AD | Poza zakresem SPN-01 |
| Pester/PSScriptAnalyzer | Plan SPN-06; NOT RUN |

## Test akceptacyjny

Z katalogu głównego repo:

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN01.ps1
```

Oczekiwany pojedynczy komunikat: SPN-01: PASS (19 fixtures, manifest, exports, pipeline). Każdy błąd musi przerwać wykonanie z wyjątkiem. Zapisz wersję PowerShell i rzeczywisty wynik; dopiero wtedy oznacz fazę VERIFIED. Nie potrzeba administratora lokalnego ani domeny. Nie łączyć z AD w tym etapie.

## Rzeczywisty dowód (operator, 2026-12-15)

- Testowany commit: fffb8d4259415c52e9ab6f2e42ca41eacebd5bd0 (gałąź feature/phase-06-spn-01-foundation).
- PowerShell: 7.6.11 Core, platforma Win32NT, OS 10.0.26300.
- Wynik zgłoszony przez operatora:

```text
SPN-01: PASS (19 fixtures, manifest, exports, pipeline)
nothing to commit, working tree clean
```

Weryfikacja obejmuje wyłącznie SPN-01; integracja AD i Pester pozostają poza zakresem. Po teście zmieniono jedynie dokumentację akceptacji i README, nie kod ani testy.

Kolejny etap: SPN-02 (inventory) po weryfikacji fundamentu.
