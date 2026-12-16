# Laboratorium Windows Update Audit (45 minut)

Wymagania: PowerShell 7.4+, kopia repozytorium i dostępny lokalny katalog TEMP. Bez administratora, domeny, WinRM i serwerów; fikcyjne KB i historyczny czas oceny. Nie jest to baseline produkcyjny.

## 1. Symulacja i eksport (10 min)

```powershell
$dir = './toolkit/SQLManiak.Windows.UpdateAudit'
$demo = Join-Path $dir 'Demos/Invoke-WindowsUpdateAuditDemo.ps1'
$lab = Join-Path $env:TEMP ('WU-training-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $lab | Out-Null
& $demo -OutputDirectory $lab -WhatIf
Get-ChildItem -LiteralPath $lab
$r = & $demo -OutputDirectory $lab
Get-ChildItem -LiteralPath $lab
```

WhatIf: katalog pusty. Wykonanie: dwa snapshoty i HTML. Ponowienie na tym samym katalogu musi odmówić nadpisania.

## 2. Baseline i wyjątki (10 min)

```powershell
$r.Compliance | Format-Table Target, ComplianceStatus, Reason
$r.Compliance | ForEach-Object { $_.Rules } | Format-List
```

NODE-A: Compliant (jawny zamiennik KB i poprawny UBR). NODE-B: NonCompliant (wyjątek BuildFloor nie usuwa naruszenia reguły restartu). NODE-C: Unknown (brak kolekcji). Wyjaśnij różnicę między brakiem dowodu i dowodem niespełnienia reguły.

## 3. Snapshot i FCI (15 min)

```powershell
$r.Delta | Format-Table Target, Source, Change, Id, BeforeValue, AfterValue
$r.Pairs | Format-Table NodeA, NodeB, Source, ComparisonStatus, Reason
Invoke-Item -LiteralPath $r.HtmlPath
```

NODE-A: potwierdzona różnica build 20348.199 → 20348.200, zmiana obserwacji KB (nie dowód instalacji). NODE-C: dwie pary NotComparable. Zidentyfikuj różnice NODE-A/NODE-B i wyjaśnij, dlaczego identyczne obserwacje nie potwierdzają gotowości do failover.

## 4. Podsumowanie (10 min)

W raporcie znajdź pokrycie źródeł, ocenę baseline, porównanie FCI oraz dostarczoną deltę. Wyjaśnij, dlaczego historyczne KB i daty nie nadają się jako wymagania produkcyjne. Zapisz tylko syntetyczny raport do materiałów szkoleniowych. Po ćwiczeniu usuń wyłącznie utworzony katalog lab, po sprawdzeniu jego ścieżki.

Opcjonalne ćwiczenie u administratora: wykonaj procedurę lokalną z [podręcznika](ADMIN-RUNBOOK-PL.md), potem jeden zatwierdzony cel PSSession. Bez zmian konfiguracji, instalacji, restartów i publikowania rzeczywistych danych.
