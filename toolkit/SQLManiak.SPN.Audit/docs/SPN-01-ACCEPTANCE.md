# SPN-01 — Acceptance

Baseline: main ac0a24ccc9c7ec13edb46df1a55c6a09fb79bb59.
Status: IMPLEMENTED / verification pending.

| Bramka | Dowód / status |
|---|---|
| Manifest, jawne eksporty i kontrakt | Dostarczono w kodzie; wykonanie NOT RUN |
| Parser, w tym port/instancja/trzeci segment | 19 syntetycznych fixtures; wykonanie NOT RUN |
| Zachowanie wejścia, kolejności, null i typu portu | Test w Test-SPN01.ps1; wykonanie NOT RUN |
| Brak zapisu AD i połączeń w rdzeniu | Przegląd źródła; parser bez adapterów sieciowych |
| PowerShell 7.6 | NOT RUN — host wykonawczy Linux nie ma pwsh |
| Testy integracyjne AD | Poza zakresem SPN-01 |
| Pester/PSScriptAnalyzer | Plan SPN-06; NOT RUN |

## Test akceptacyjny

Z katalogu głównego repo:

```powershell
pwsh -NoProfile -File ./toolkit/SQLManiak.SPN.Audit/Tests/Test-SPN01.ps1
```

Oczekiwany pojedynczy komunikat: SPN-01: PASS (19 fixtures, manifest, exports, pipeline). Każdy błąd musi przerwać wykonanie z wyjątkiem. Zapisz wersję PowerShell i rzeczywisty wynik; dopiero wtedy oznacz fazę VERIFIED. Nie potrzeba administratora lokalnego ani domeny. Nie łączyć z AD w tym etapie.

Kolejny etap: SPN-02 (inventory) po weryfikacji fundamentu.
