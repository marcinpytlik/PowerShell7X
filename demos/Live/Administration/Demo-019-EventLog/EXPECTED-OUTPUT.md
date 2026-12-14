# Demo 019 — Oczekiwane wyniki

Baseline kodu: b1255f94. Kontrakt i interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

Log=System, Start/End z oknem Hours, MaxEvents zgodny z parametrem. SampleCount od 0 do MaxEvents, LimitReached równe (SampleCount == MaxEvents). Groups zawiera ProviderName, EventId, Count; Levels zawiera Level, LevelName, Count. Sumy wszystkich grup i poziomów odpowiadają SampleCount. Konsola pokazuje najwyżej 10 grup i ostrzeżenie przy osiągnięciu limitu. Pusty raport może być prawidłowy.

## Kryteria akceptacji i zmienność

PASS: właściwy dziennik i okno, SampleCount w zakresie, zgodna flaga limitu, obie sumy równe SampleCount, brak nieobsłużonego błędu. Liczności providerów i poziomów są zależne od środowiska, nie oczekujemy konkretnych Event ID. FAIL: błędna agregacja, przekroczenie limitu albo ukryty błąd dostępu.

## W razie błędu

Przy odmowie dostępu nie zamieniaj błędu na pusty raport. Dla krótszej próby wybierz -Hours 1 -MaxEvents 50; zaznacz zmianę. Przy braku zdarzeń pokaż poprawny pusty raport. Nie czyść logu i nie eksportuj wrażliwych treści. Zachowaj komunikat diagnostyczny bez prywatnych danych środowiska; nie oznaczaj niewykonanego testu jako PASS.
