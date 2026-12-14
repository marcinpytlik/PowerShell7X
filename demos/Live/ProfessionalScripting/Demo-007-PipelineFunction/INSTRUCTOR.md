# Demo 007 — Cykl życia funkcji pipeline

Czas: 7 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik potrafi wyjaśnić begin/process/end/clean oraz przewidzieć, co stanie się przy wcześniejszym zatrzymaniu pipeline.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. PowerShell 7.6.x. Funkcja zapisuje obiekty na success stream, a komunikaty cyklu życia przez Write-Host. Nie wykonuje operacji na plikach.

## Harmonogram

- 0–1 min — zapytaj, ile razy wykona się process dla pięciu wartości.
- 1–2 min — omów ValueFromPipeline oraz begin.
- 2–3 min — pokaż process i obiekt Value/Square.
- 3–5 min — uruchom pełny i skrócony pipeline zawarte w skrypcie.
- 5–6 min — porównaj end oraz clean.
- 6–7 min — omów sprzątanie zasobów i pytania.

## Polecenia na żywo

```powershell
./Demo.ps1
& {
    . ./Demo.ps1 | Out-Host
    2..4 | ConvertTo-LabMetric
}
```

Pierwsze wywołanie jest właściwą demonstracją. Dalsze polecenia są opcjonalnym rozszerzeniem instruktorskim.

## Omówienie kodu

begin inicjalizuje licznik raz na wywołanie. process wykonuje się dla kolejnych przekazanych wartości i emituje obiekty. end raportuje licznik przy normalnym zakończeniu. clean wykonuje kod sprzątający również przy zatrzymaniu pipeline przez Select-Object -First 1; tutaj wyłącznie wypisuje znacznik, nie zwalnia realnego zasobu. Komunikaty Write-Host nie są obiektami wyniku success stream. Kolejność wizualna tabeli i komunikatów może zależeć od formatowania hosta.

## Pytania i odpowiedzi

**Czy end jest gwarantowane po Select-Object -First 1?** Nie, w tym scenariuszu jest pomijane.

**Czy clean zastępuje każde finally?** Nie, dotyczy cyklu życia funkcji pipeline.

**Czy clean powinno emitować dane na success stream?** Nie; takie wyjście jest odrzucane.

## Pułapki i plan awaryjny

Jeżeli tabela utrudnia odczyt kolejności, skup się na znacznikach begin/end/clean i liczbie zwróconych obiektów. Nie wyciągaj wniosków z samej kolejności renderowania tabeli. Nie zamieniaj skróconego pipeline na wcześniejsze materializowanie całej tablicy. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Przetwarzanie strumieniowe zdarzeń, przygotowanie połączenia raz w begin i zwalnianie zasobów w clean. Produkcyjny cleanup wymaga odrębnych testów wyjątków i anulowania.
