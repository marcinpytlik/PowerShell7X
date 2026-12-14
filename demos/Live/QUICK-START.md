# Instructor Quick Start — Training Release candidate

## Przed szkoleniem

Uruchom PowerShell 7.6+ na zatwierdzonym Windows LAB, w zaufanym checkout. Nie używaj produkcji. Nie instalujemy zależności automatycznie. Sprawdź wolne miejsce, Pester 5+, ThreadJob, SqlServer (jeśli pokazujesz SQL), domyślną aplikację HTML. Nie wyświetlaj danych rzeczywistego hosta (procesy, certyfikaty, zdarzenia) uczestnikom bez zgody; użyj maszyny szkoleniowej.

```powershell
git status --short
git log -1 --oneline
$PSVersionTable
./demos/Live/Invoke-Demo.ps1 -Preflight
./demos/Live/Test-TrainingRelease.ps1
```

Oczekuj 29 standardowych PASS i jednego celowego SKIP dla SQL; smoke nie wykonuje opcjonalnych operacji. Każdy inny SKIP/FAIL blokuje pełną akceptację na Windows. Nie próbuj naprawiać środowiska w trakcie prezentacji. Wybierz [Training Tracks](TRAINING-TRACKS.md).

## Podczas zajęć

```powershell
./demos/Live/Invoke-Demo.ps1 -List
./demos/Live/Invoke-Demo.ps1 -Id '006' -ShowInstructor
./demos/Live/Invoke-Demo.ps1 -Id '006' -ShowExpectedOutput
./demos/Live/Invoke-Demo.ps1 -Id '006'
```

Zmieniaj Id zgodnie z kolejnością ścieżki. Każde demo: problem, kod, wykonanie, interpretacja. Polecenia powyżej nie wymagają zmiany katalogu, o ile jesteś w głównym katalogu repo. Pomiary 004/011/015 zależą od sprzętu; 011 symuluje oczekiwanie I/O, nie CPU.

## Opcjonalny HTML

```powershell
./demos/Live/Invoke-Demo.ps1 -Id '027' -Preview
```

Obejrzyj raport, zamknij podgląd, wróć do konsoli i naciśnij Enter. Bez GUI użyj zwykłego Id 027; nie otwiera przeglądarki.

## Opcjonalny Authenticode

Domyślne Id 024 pokazuje inspekcję bez podpisywania. Jeżeli przygotowałeś dedykowany certyfikat testowy, wykonaj poniższe polecenie. Nie używaj klucza produkcyjnego, nie dodawaj certyfikatu do Root. Utworzenie i usunięcie własnego certyfikatu pozostaje odpowiedzialnością instruktora.

```powershell
./demos/Live/Invoke-Demo.ps1 -Id '024' -LabCertificate $LabCertificate -ApproveLabSigning
```

Oczekuj dowodu podpisania i HashMismatch po modyfikacji. UnknownError z UntrustedRootCorroborated nie oznacza zaufanego podpisu. Szczegóły: [Optional modes](OPTIONAL-MODES.md).

## Opcjonalny SQL Server

Sprawdź własny dedykowany LAB i poświadczenia przed szkoleniem. Przykład wyłącznie dla lokalnego, zatwierdzonego kontenera; port i baza muszą odpowiadać rzeczywistemu LAB. Nie uruchamiaj na produkcji.

```powershell
$Credential = Get-Credential -UserName 'powershell7x_probe' -Message 'SQL LAB'
try {
    ./demos/Live/Invoke-Demo.ps1 -Id '030' -ServerInstance 'tcp:127.0.0.1,15441' -Database 'PowerShell7XLiveLab' -Credential $Credential -ApproveSqlLab -TrustLabCertificate
}
finally {
    if ($null -ne $Credential) { $Credential.Password.Dispose() }
    Remove-Variable Credential -ErrorAction SilentlyContinue
}
```

TrustLabCertificate wyłącznie jawny IPv4 loopback; szyfrowanie żądane Mandatory, bez weryfikacji tożsamości serwera. Przy zaufanym certyfikacie pomiń wyjątek. Jeśli SQL nie działa, pokaż EXPECTED-OUTPUT.md zamiast zmieniać hasła lub konfigurację podczas zajęć. Error 18456: sprawdź log SQL na LAB, nie powtarzaj wielokrotnie błędnego hasła. [SQL Guards](SQL-GUARDS.md).

## Plan awaryjny

| Problem | Reakcja |
|---|---|
| Demo BLOCKED | Pomiń i otwórz EXPECTED-OUTPUT.md; nie instaluj na żywo |
| Benchmark trwa dłużej | Omów algorytm i wcześniejszy przykładowy wynik; nie przedstawiaj go jako nowego pomiaru |
| Brak GUI | Standardowy 027 |
| Brak certyfikatu | Standardowy 024 |
| Brak SQL | Zastąp 030 przez 025 albo omów oczekiwany wynik |
| FAIL runnera | Sprawdź Reason, ErrorType, dokumentację; kontynuuj kolejnym pojedynczym demo, nie obchodź guards |

Po szkoleniu sprawdź git status i własne zasoby LAB. Nie usuwaj cudzych plików, jobów ani certyfikatów. [Release scope](acceptance/TRAINING-RELEASE.md).
