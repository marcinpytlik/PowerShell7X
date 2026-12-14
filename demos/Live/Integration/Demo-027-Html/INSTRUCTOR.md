# Demo 027 — HTML Reporting — obiekty, UTF-8 i podgląd

Czas: 7 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

Uczestnik potrafi oddzielić dane obiektowe od prezentacji HTML, rozumie jednostki pamięci i weryfikuje raport zarówno automatycznie, jak i wizualnie.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji. Lokalny zapis do katalogu tymczasowego. Preview wymaga interaktywnego hosta i skojarzenia HTML z aplikacją. Nie pokazuj danych procesów z wrażliwego środowiska; brak zewnętrznych zasobów CSS.

## Harmonogram

- 0–1 min — zapytaj, czym różni się raport HTML od eksportu danych.
- 1–2 min — pokaż top 10 procesów i WorkingSetMiB.
- 2–3 min — omów ConvertTo-Html, CSS i deklarację charset.
- 3–5 min — wykonaj PassThru, następnie Preview i obejrzyj raport.
- 5–6 min — zamknij podgląd, naciśnij Enter i sprawdź CleanedUp.
- 6–7 min — omów ograniczenia automatycznych asercji i publikacji raportów.

## Polecenia na żywo

```powershell
$r = ./Demo.ps1 -PassThru
$r | Format-List
# Osobne wywołanie interaktywne:
./Demo.ps1 -Preview
# Obejrzyj raport, zamknij podgląd i naciśnij Enter w konsoli.
```

Polecenia uzupełniające służą interpretacji i dodatkowej kontroli instruktorskiej.

## Omówienie kodu

Get-Process sortuje WorkingSet64 malejąco i wybiera do 10 procesów. WorkingSetMiB to bajty / 1MB (1048576), nie pamięć prywatna. ConvertTo-Html generuje tabelę z projekcji Name, Id, WorkingSetMiB; własny Head zawiera deklarację UTF-8, tytuł i osadzony CSS. Set-Content -Encoding utf8 zapisuje plik; Get-Content -Raw służy sprawdzeniu znaczników. HasTable, HasUtf8, HasStyle i HasSummary są testami obecności konkretnych ciągów znaków, a nie walidacją DOM, poprawności CSS ani pełnego roundtrip znaków Unicode. Preview wywołuje Invoke-Item i czeka na Read-Host; nie jest automatycznym dowodem renderowania. Preview i PassThru są wzajemnie wykluczające się. finally usuwa katalog, CleanedUp sprawdza jego brak. Dwa wywołania tworzą oddzielne migawki, więc liczba bajtów i procesy mogą się różnić.

## Pytania i odpowiedzi

**Czy HasUtf8 dowodzi poprawności każdego znaku?** Nie, sprawdza deklarację; kod dodatkowo jawnie wybiera kodowanie zapisu.

**Czy WorkingSetMiB to pamięć prywatna?** Nie.

**Czy Preview można połączyć z PassThru?** Nie; skrypt odrzuca tę kombinację.

**Czy raport istnieje po zakończeniu?** Nie, fixture jest tymczasowa.

## Pułapki i plan awaryjny

Bez GUI wykonaj tylko PassThru i oznacz podgląd jako NOT_TESTED. Jeśli aplikacja HTML się nie otworzy, nie zmieniaj skojarzeń automatycznie. Jeśli skrypt czeka na Enter, zakończ oglądanie przed potwierdzeniem. Nie publikuj raportu zawierającego rzeczywiste dane bez przeglądu. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Lokalne raporty Daily Health Check i prezentacja metryk. Produkcyjnie dodaj kontrolę kodowania i treści, ochronę danych, bezpieczną obsługę wstawianego HTML oraz oddzielną politykę przechowywania.
