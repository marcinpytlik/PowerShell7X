# Demo 027 — HTML Reporting

Czas: 7 min. LD-03E — oczekuje na lokalną akceptację.

```powershell
./Demo.ps1
$r = ./Demo.ps1 -PassThru
./Demo.ps1 -Preview
```

Raport top 10 procesów według working set, MiB, CSS osadzony lokalnie, podsumowanie i tabela HTML. Omów ConvertTo-Html i różnicę między obiektami a prezentacją. PassThru raportuje liczbę wierszy, bajty, obecność tabeli, CSS i podsumowania oraz cleanup. Preview otwiera domyślną aplikację HTML i czeka na Enter przed usunięciem pliku; nie łącz go z PassThru. Wymaga sesji interaktywnej i skojarzenia HTML. Domyślnie bez przeglądarki, bez zewnętrznych zasobów. Dane procesów są lokalne; nie publikuj raportu bez przeglądu.
