# Demo 029 — Pester — testy kontraktu i przypadki graniczne

Czas: 7 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik rozumie discovery/run, BeforeAll, Describe/It, Should -Be i Should -Throw oraz kryteria akceptacji automatycznych testów.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Sprawdź Get-Module -ListAvailable Pester. Wymagany Pester >= 5.0 zgodnie z kodem, bez instalowania modułu podczas zajęć. Demo tworzy osobną funkcję testową, nie używa implementacji Demo 006.

## Harmonogram

- 0–1 min — zapytaj, czy poprawny pojedynczy wynik dowodzi poprawności funkcji.
- 1–2 min — omów kontrakt DailyGiB i Days oraz typ decimal.
- 2–3 min — pokaż fixture funkcji, plik testowy i BeforeAll.
- 3–5 min — uruchom Pester; omów siedem przypadków i discovery.
- 5–6 min — pokaż raport PassThru i warunek zaliczenia.
- 6–7 min — omów ograniczenia pokrycia i zastosowanie CI.

## Polecenia na żywo

```powershell
Get-Module -ListAvailable Pester | Select-Object Name,Version
./Demo.ps1
$r = ./Demo.ps1 -PassThru
$r | Format-List
```

Polecenia uzupełniające służą interpretacji i dodatkowej kontroli instruktorskiej.

## Omówienie kodu

Skrypt tworzy Storage.ps1 oraz Storage.Tests.ps1 w unikalnym katalogu. Funkcja przyjmuje obowiązkowy decimal DailyGiB w zakresie 0..1000000 i int Days 1..365. Zwraca iloczyn, bez konwersji jednostek. BeforeAll ładuje funkcję do zakresu testów podczas wykonania. Describe grupuje przypadki, It definiuje testy; Should -Be porównuje wynik, Should -Throw wymaga wyjątku z bloku skryptowego. Cztery przypadki poprawne: 25*30=750, 1.5*2=3, 0*1=0, 1*365=365. Trzy negatywne: -1 GiB, Days=0, Days=366. Nie testujemy wszystkich granic DailyGiB, typów wejściowych ani dokładnego typu wyjątku. Invoke-Pester -PassThru zwraca raport, a skrypt sam wymaga Result=Passed, TotalCount=7, PassedCount=7 i FailedCount=0. finally usuwa fixture; CleanedUp sprawdza brak katalogu. Nie jest to dowód pokrycia całej biblioteki demonstracji.

## Pytania i odpowiedzi

**Czy Should -Throw sprawdza dokładny typ wyjątku?** Nie w tych testach.

**Dlaczego BeforeAll, a nie dot-source podczas discovery?** Funkcja ma być dostępna w fazie wykonania testów.

**Czy 7/7 oznacza 100% code coverage?** Nie, nie mierzymy pokrycia.

**Dlaczego zero jest tutaj poprawne, a w Demo 006 nie?** To osobne funkcje z odmiennymi kontraktami.

## Pułapki i plan awaryjny

Jeśli Pester nie jest dostępny, oznacz demo jako NOT_TESTED, nie instaluj modułu automatycznie. Przy niezaliczonym teście zachowaj komunikat i nie zmieniaj asercji, aby wymusić PASS. Nie szukaj plików po wykonaniu — są celowo usuwane. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Regresja modułów administracyjnych i walidacja funkcji przed wdrożeniem; w CI dodaj izolację zależności, kontrolę wersji, przypadki negatywne i raportowanie.
