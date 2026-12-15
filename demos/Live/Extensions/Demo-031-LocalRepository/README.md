# Demo 031 — Lokalne repozytorium skryptów PowerShell

Czas: 7 minut. Wymaga Microsoft.PowerShell.PSResourceGet, bez instalowania modułu podczas zajęć.

## Cel
Własny odpowiednik galerii pakietów, na lokalnym systemie plików. To nie repozytorium Git: Git służy wersjonowaniu źródeł, PSResourceGet dystrybucji wersjonowanych pakietów. Nie potrzebujemy serwera HTTP ani Internetu dla tej fikstury.

## Prowadzenie
- 0–1 min: wyjaśnij różnicę między Git, katalogiem plików i repozytorium pakietów.
- 1–2 min: pokaż Feed, Source, Download oraz Register-PSResourceRepository.
- 2–3 min: pokaż New-PSScriptFileInfo, wersję, autora, opis i Test-PSScriptFileInfo.
- 3–5 min: Publish-PSResource, Find-PSResource, Save-PSResource.
- 5–6 min: porównaj SHA256 oryginału i pobranego pliku.
- 6–7 min: omów zaufanie, ACL udziału SMB i cleanup.

```powershell
Get-Module -ListAvailable Microsoft.PowerShell.PSResourceGet
./demos/Live/Extensions/Demo-031-LocalRepository/Demo.ps1 -ApproveLabRepository
```

Skrypt tworzy katalog z unikalną nazwą, tymczasowo rejestruje repozytorium, publikuje skrypt 1.0.0, wyszukuje go i pobiera do własnego katalogu (bez instalacji do PATH i bez wykonania pobranego kodu). W finally wyrejestrowuje własne repozytorium i usuwa własną fiksturę. Pierwsze użycie PSResourceGet może zainicjalizować domyślne rejestracje; porównanie stanu zaczyna się po tej inicjalizacji. TrustRepository dotyczy tego jednego pobrania z własnego LAB, nie jest weryfikacją podpisu. Hash potwierdza zgodność pliku, nie pochodzenie pakietu.

Oczekuj jednego pakietu .nupkg, jednej znalezionej wersji 1.0.0, HashMatches=True i DEMO 031: PASS. Jeśli pakiet nie działa z daną wersją modułu, nie przełączaj na PSGallery ani nie ignoruj błędów. W produkcji zaplanuj ACL, oddzielne uprawnienia publikowania i pobierania, podpisywanie i wersjonowanie. Nie usuwaj istniejących repozytoriów.

Microsoft Learn: [PSResourceGet repositories](https://learn.microsoft.com/powershell/gallery/powershellget/supported-repositories?view=powershellget-3.x), [New-PSScriptFileInfo](https://learn.microsoft.com/powershell/module/microsoft.powershell.psresourceget/new-psscriptfileinfo), [Publish-PSResource](https://learn.microsoft.com/powershell/module/microsoft.powershell.psresourceget/publish-psresource), [Save-PSResource](https://learn.microsoft.com/powershell/module/microsoft.powershell.psresourceget/save-psresource).
