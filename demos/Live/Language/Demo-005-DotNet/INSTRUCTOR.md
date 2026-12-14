# Demo 005 — Integracja z .NET

Czas: 6 min. Scenariusz dla instruktora. Baseline kodu: b1255f94.

## Cel dydaktyczny

PowerShell daje dostęp do klas platformy bez osobnego programu C#.

## Przygotowanie

PowerShell 7.6.x, katalog tej demonstracji, lokalna sesja laboratoryjna. Sprawdź wcześniej `pwsh -NoProfile -File ./Demo.ps1`. Nie zmieniaj konfiguracji produkcyjnej.

## Harmonogram

- 0–1 min: zapytaj, czy Base64 szyfruje.
- 1–2 min: wyjaśnij UTF-8 i bajty.
- 2–4 min: uruchom Demo.ps1 i pokaż SHA256, Base64 i częstotliwość Stopwatch.
- 4–5 min: omów metody statyczne :: oraz reprezentację binarną.
- 5–6 min: podsumuj zastosowania.

## Polecenia na żywo

```powershell
./Demo.ps1
[Text.Encoding]::UTF8.GetBytes('PowerShell'); [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes('PowerShell'))
```

## Omówienie kodu

UTF8.GetBytes tworzy bajty wejściowe. SHA256.HashData oblicza 32-bajtowy skrót, ToHexString reprezentuje go jako 64 znaki hex. Base64 jest odwracalnym kodowaniem. Stopwatch.Frequency oznacza ticki na sekundę, nie czas trwania operacji.

## Pytania i odpowiedzi

Czy hash jest szyfrowaniem? Nie. Czy Base64 chroni sekret? Nie. Czy Frequency to czas wykonania? Nie.

## Pułapki i plan awaryjny

Jeżeli metoda niedostępna, sprawdź runtime z Demo 001. Nie pokazuj prawdziwych sekretów jako danych wejściowych. W razie niepowodzenia pokaż [oczekiwany wynik](EXPECTED-OUTPUT.md), oznaczając go jako przykład, nie wynik wykonania.

## Zastosowanie administracyjne

Sprawdzanie integralności, kodowanie danych do API i pomiary czasu.
