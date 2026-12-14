# Demo 014 — Runspace Pool i jawne zarządzanie zasobami

Czas: 7 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik rozumie ograniczoną pulę runspace, asynchroniczne uchwyty BeginInvoke/EndInvoke i obowiązek Dispose.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. PowerShell 7.6.x z dostępnymi akceleratorami typów runspacefactory i powershell. Demo wykonuje wyłącznie sześć lokalnych obliczeń z opóźnieniem 300 ms.

## Harmonogram

- 0–1 min — zapytaj, czy potrzebujemy sześciu oddzielnych procesów dla sześciu zadań.
- 1–2 min — omów CreateRunspacePool(1,3) i Open.
- 2–3 min — pokaż obiekty PowerShell, AddScript, AddArgument.
- 3–5 min — uruchom demo; wyjaśnij BeginInvoke, uchwyty i EndInvoke.
- 5–6 min — omów HadErrors, zwalnianie workerów i puli.
- 6–7 min — porównaj ręczny model z ForEach-Object -Parallel.

## Polecenia na żywo

```powershell
$r = @(./Demo.ps1)
$r
if ($r.Count -ne 6 -or ($r -join ',') -ne '1,4,9,16,25,36') {
    throw 'Unexpected runspace output'
}
```

Polecenia poza właściwym wywołaniem Demo.ps1 stanowią rozszerzenie instruktorskie.

## Omówienie kodu

Pula ma minimum 1 i maksimum 3 runspace. Po Open każdy z sześciu obiektów PowerShell otrzymuje tę samą pulę, skrypt param($n), wartość argumentu i uchwyt BeginInvoke. Zadania są zgłaszane przed odbiorem; EndInvoke odbiera wynik w kolejności listy workerów, co nie dowodzi kolejności ukończenia. HadErrors wykrywa zarejestrowane błędy workera. finally wywołuje Dispose na obiektach PowerShell i puli; wewnętrzny catch zwalnia obiekt, jeśli jego przygotowanie zawiedzie. Nie ma mechanizmu timeoutu/anulowania ani bezpośredniego pomiaru maksymalnej współbieżności. Nie należy traktować tego krótkiego przykładu jako kompletnego schedulera produkcyjnego.

## Pytania i odpowiedzi

**Czy pula o max=3 tworzy sześć wątków roboczych jednocześnie?** Nie gwarantuje sześciu równoległych operacji; ogranicza aktywne runspace do trzech.

**Czy BeginInvoke blokuje do końca zadania?** Nie, zwraca uchwyt operacji asynchronicznej.

**Czy EndInvoke w kolejności zgłoszenia dowodzi takiej kolejności wykonania?** Nie.

**Dlaczego Dispose jest istotne?** Obiekty PowerShell i pula utrzymują zasoby; nie należy polegać wyłącznie na GC.

## Pułapki i plan awaryjny

Jeżeli pojawi się wyjątek, pokaż jego kontekst i blok finally, nie wyłączaj HadErrors. Nie uruchamiaj wersji bez Dispose. W razie zawieszenia nie twierdź, że skrypt ma timeout; przerwij własną demonstrację. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Kontrolowana współbieżność wielu odczytów administracyjnych, gdy potrzebna jest jawna kontrola nad cyklem życia runspace. Dla prostych przypadków preferuj prostszy model, a produkcyjnie dodaj anulowanie, timeout i obsługę wielu błędów sprzątania.
