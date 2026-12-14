# Demo 015 — Array Growth i wydajność kolekcji

Czas: 6 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik rozumie koszt wielokrotnej rozbudowy tablicy, rolę List[int] i naturalnego outputu oraz potrafi interpretować uczciwie porównane wyniki.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Przed szkoleniem wykonaj `pwsh -NoProfile -File ./Demo.ps1`. Zarezerwuj czas na domyślny benchmark; koszt zależy od wersji PowerShell, runtime i sprzętu. Przy wolnej maszynie wybierz mniejsze rozmiary. Nie uruchamiaj jednocześnie innych benchmarków.

## Harmonogram

- 0–1 min — zapytaj, co dzieje się przy wielokrotnym dodawaniu elementów do tablicy.
- 1–2 min — pokaż Array +=, List[int].Add i naturalny output.
- 2–3 min — wyjaśnij warm-up, rotację prób i pełną asercję wyników.
- 3–4 min — uruchom benchmark; porównaj zachowanie dla trzech rozmiarów.
- 4–5 min — omów medianę, min/max i wpływ materializacji.
- 5–6 min — zapytaj o wybór kolekcji oraz zależność od wersji runtime.

## Polecenia na żywo

```powershell
$r = @(./Demo.ps1 -Sizes @(1000,10000,50000) -Trials 5)
$r | Format-Table -AutoSize
# Krótsza wersja, jeśli potrzebna:
# ./Demo.ps1 -Sizes @(1000,10000) -Trials 3
```

Polecenia poza właściwym wywołaniem Demo.ps1 stanowią rozszerzenie instruktorskie.

## Omówienie kodu

Array += rozbudowuje tablicę w pętli; klasyczny mechanizm może wielokrotnie alokować i kopiować elementy, ale rzeczywisty koszt zależy od optymalizacji wersji PowerShell. Nie zakładaj z góry konkretnej złożoności implementacji 7.6. List[int] to typowana kolekcja z dynamiczną pojemnością; Add nie emituje indeksu jak ArrayList.Add. Natural output emituje liczby do success stream, a wywołujący materializuje je przez @(...). Każda metoda zwraca wartości od 1 do Size. Stopwatch mierzy cały workload wraz z emisją i materializacją; Assert-Result po zatrzymaniu zegara sprawdza wszystkie wartości i kolejność. Jedna rozgrzewka na metodę i rozmiar, rotacja kolejności, pięć domyślnych pomiarów. Nie mierzymy alokacji, GC ani zużycia pamięci niezależnie.

## Pytania i odpowiedzi

**Czy List[int] zawsze wygrywa z Array +=?** Nie; zależy od rozmiaru, runtime i sposobu zbierania wyników.

**Czy naturalny output nie alokuje pamięci?** Nie można tego twierdzić, szczególnie gdy cały wynik materializujemy w tablicy.

**Czy mediana wystarczy do oceny?** W tym demo uzupełniamy ją min/max i asercją semantyczną; dla poważnego benchmarku potrzeba szerszej metodologii.

**Czy szybka metoda z innym wynikiem może wygrać?** Nie, asercja przerwie pomiar.

## Pułapki i plan awaryjny

Jeżeli domyślny benchmark trwa zbyt długo, użyj -Sizes @(1000,10000) -Trials 3 i opisz zmianę parametrów. Nie porównuj wyników z innym rozmiarem lub liczbą prób bez zaznaczenia różnicy. Nie narzucaj zwycięzcy i nie ukrywaj błędów asercji. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Budowanie raportów z tysięcy obiektów, agregacja wyników skanowania i przetwarzanie dużych zbiorów metadanych. Wybór metody poprzedź pomiarem rzeczywistego workloadu.
