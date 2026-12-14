# Demo 001 — Oczekiwane wyniki

Baseline kodu: b1255f94. Poniżej kontrakt i przykładowa interpretacja, nie zapis rzeczywistej sesji.

## Uruchomienie

```powershell
./Demo.ps1
```

## Oczekiwane wyniki

PSVersion 7.6.x (lub nowsza zgodna wersja), PSEdition Core; FrameworkDescription odpowiada faktycznemu runtime. Jeżeli powershell.exe jest dostępny na Windows, druga tabela pokazuje jego wersję (typowo 5.1) i Desktop. Brak drugiej tabeli poza tym warunkiem jest poprawny.

## Kryteria akceptacji i zmienność

Wersja, platforma, OS oraz FrameworkDescription zależą od instalacji. Nie wymagaj konkretnego patcha .NET. FAIL: błąd uruchomienia skryptu lub niezgodny runtime z wymaganiem #Requires.

## W razie błędu

Nie zakładaj obecności powershell.exe poza Windows. Jeśli go brak, pokaż tylko pierwszą tabelę. Nie instaluj nic podczas demo. Zachowaj komunikat błędu bez prywatnych danych środowiska i nie oznaczaj niewykonanego testu jako PASS.
