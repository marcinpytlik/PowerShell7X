# Phase 01C.1 — Command & Module Inventory

Punkt odniesienia: d0057f27222e9084e9555e1f184831627e023908. Odczytujemy obiekty przez git cat-file, bez checkoutu i wykonywania kodu upstream.

## Metoda
- 24 dokumenty lab/answer-key oraz 69 demo/lab assets: 93 źródła, również CSV i XML (jawnie klasyfikowane jako dane).
- Markdown: parser AST dla bloków fenced oznaczonych powershell, ps, ps1 oraz bloków bez języka (heurystyka); dodatkowo regex nazw Verb-Noun w całej treści.
- TXT: parser AST dla całego pliku tekstowego, nawet jeśli zawiera prozę; błędy parsera są odnotowane. Regex stanowi niezależne uzupełnienie.
- AST: statyczne nazwy, aliasy, wywołania z kwalifikatorem modułu i narzędzia zewnętrzne; dynamiczne nazwy liczone osobno.
- Regex: kandydaci, nie dowód wywołania; możliwe fałszywe trafienia, nazwy w komentarzach i pominięcia.
- Moduł jawnie kwalifikowany w nazwie to wskazówka; pozostałe przypisania pochodzą z ograniczonej tabeli hipotez. Nie importujemy modułów, nie instalujemy pakietów, nie wywołujemy poleceń upstream.

Wynik: JSON w artifacts/phase-01c1 (ignorowany przez Git). Zawiera wyłącznie nazwy, ścieżki, numery linii, statusy, hashe i hipotezy modułów; nie zapisuje treści poleceń ani argumentów. Nie publikować bez przeglądu.

## Uruchomienie

```powershell
$UpstreamPath = Join-Path (Split-Path (Get-Location).Path -Parent) 'AZ040-Upstream'
pwsh -NoProfile -File ./scripts/New-CommandInventory.ps1 -UpstreamPath $UpstreamPath
pwsh -NoProfile -File ./scripts/Test-Phase01C1.ps1 -UpstreamPath $UpstreamPath
```

Etap 01C.2 wykorzysta wynik do macierzy host/OS/moduł. 01C.3 przygotuje niezależny probe dostępności. 01C.4 zbierze dowody z hostów. Wszystkie rekordy runtime pozostają NOT_TESTED.
