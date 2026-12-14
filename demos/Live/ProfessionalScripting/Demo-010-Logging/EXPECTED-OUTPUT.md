# Demo 010 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Trzy zapisane rekordy INFO, ERROR, INFO; wyświetlony dokładnie jeden odtworzony obiekt: Level=ERROR, Operation=Demo, Utc odpowiadający czasowi wykonania. Dodatkowy przykład pokazuje fikcyjny JSON i obiekt Operation=Example. Plik i katalog podstawowej demonstracji zostają usunięte.

## Kryteria akceptacji i zmienność

PASS: dokładnie jeden rekord wyniku podstawowego z Level=ERROR oraz Operation=Demo, czas UTC możliwy do zinterpretowania, brak nowego katalogu tymczasowego. Konkretna wartość i sposób renderowania Utc zależą od wykonania i konwersji JSON. FAIL: wyświetlenie INFO, brak ERROR, błąd parsowania lub wyciek zasobów.

## W razie błędu

Nie szukaj events.jsonl po zakończeniu skryptu — został celowo usunięty. Pokaż dodatkowy przykład w pamięci. Przy błędzie parsowania sprawdź rekord osobno, nie ignoruj go automatycznie. Nie publikuj prawdziwych logów bez anonimizacji. Zachowaj komunikat diagnostyczny bez prywatnych danych środowiska; nie oznaczaj niewykonanego testu jako PASS.
