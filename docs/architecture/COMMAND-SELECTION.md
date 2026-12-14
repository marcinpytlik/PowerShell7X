# REV01 / REV03 — wybór poleceń

111 wystąpień kandydatów poleceń w 43 lekcjach (nie liczba unikalnych poleceń). Tryby: LOCAL_FIXTURE_CANDIDATE, WINDOWS_LAB_CANDIDATE, DEPENDENCY_CANDIDATE, OFFLINE_REFERENCE, DESIGN_ONLY. Żaden nie jest automatycznie dopuszczony do uruchomienia. Każdy wymaga weryfikacji faktycznego kodu, argumentów, hosta, zależności, danych, tożsamości i skutków w 02C/03/04/05. Pester/Analyzer/SecretManagement/SqlServer i Git wymagają pinów i testów; dostęp do chmury nie jest wymagany. Invoke-Expression i nieprzejrzyste dynamiczne wywołania nie są kandydatami; nierozstrzygnięte skrypty i aliasy pozostają wyłączone. 369 UNKNOWN, 44 dependency i 41 context review to historyczne populacje, nie lista obecnych błędów. REV01/03 nadal OPEN; 02C/02E muszą rozliczyć wybrane przykłady i jawne wyłączenia. Nie wykonano porównania wszystkich historycznych komórek ani testu kompatybilności.

## Reguły wyłączeń według profilu

Wszystkie 34 reguły z przypiętego rejestru: brak dopuszczenia do wykonania na wskazanym profilu; ewentualna alternatywa wymaga weryfikacji. Referencja offline może omawiać polecenie bez wykonania.

| Polecenie | Profil | Proponowana alternatywa |
|---|---|---|
| Get-WmiObject | PS76_WINDOWS | Get-CimInstance |
| Invoke-WmiMethod | PS76_WINDOWS | Invoke-CimMethod |
| Get-EventLog | PS76_WINDOWS | Get-WinEvent |
| Register-ScheduledJob | PS76_WINDOWS | Register-ScheduledTask + New-ScheduledTaskAction + pwsh.exe |
| Get-ScheduledJob | PS76_WINDOWS | Get-ScheduledTask + Get-ScheduledTaskInfo |
| New-JobTrigger | PS76_WINDOWS | New-ScheduledTaskTrigger |
| New-ScheduledJobOption | PS76_WINDOWS | New-ScheduledTaskSettingsSet |
| Connect-SPOService | PS76_WINDOWS | Verify installed SPO module; evaluate Windows compatibility or supported alternative API |
| Get-WmiObject | PS76_LINUX | Windows management endpoint or Linux-native management API |
| Invoke-WmiMethod | PS76_LINUX | Windows management endpoint or Linux-native management API |
| Get-CimInstance | PS76_LINUX | Windows management endpoint or Linux-native management API |
| Get-CimClass | PS76_LINUX | Windows management endpoint or Linux-native management API |
| Invoke-CimMethod | PS76_LINUX | Windows management endpoint or Linux-native management API |
| New-CimSession | PS76_LINUX | Windows management endpoint or Linux-native management API |
| Remove-CimSession | PS76_LINUX | Windows management endpoint or Linux-native management API |
| Get-EventLog | PS76_LINUX | journalctl or remote Windows event log endpoint |
| Get-WinEvent | PS76_LINUX | journalctl or remote Windows event log endpoint |
| Register-ScheduledJob | PS76_LINUX | systemd timers/services or cron + pwsh |
| Get-ScheduledJob | PS76_LINUX | systemd timers/services or cron + pwsh |
| New-JobTrigger | PS76_LINUX | systemd timers/services or cron + pwsh |
| New-ScheduledJobOption | PS76_LINUX | systemd timers/services or cron + pwsh |
| Get-Service | PS76_LINUX | systemctl on systemd distributions |
| Set-Service | PS76_LINUX | systemctl on systemd distributions |
| Start-Service | PS76_LINUX | systemctl on systemd distributions |
| Stop-Service | PS76_LINUX | systemctl on systemd distributions |
| Restart-Service | PS76_LINUX | systemctl on systemd distributions |
| Set-ExecutionPolicy | PS76_LINUX | Document Linux execution model and file permissions |
| Enable-PSRemoting | PS76_LINUX | Configure PowerShell SSH remoting endpoint |
| Get-ADUser | PS76_LINUX | Remote approved Windows AD management endpoint |
| Set-ADUser | PS76_LINUX | Remote approved Windows AD management endpoint |
| New-ADUser | PS76_LINUX | Remote approved Windows AD management endpoint |
| Get-ADComputer | PS76_LINUX | Remote approved Windows AD management endpoint |
| Get-NetFirewallRule | PS76_LINUX | Distribution-specific firewall inspection |
| Connect-SPOService | PS76_LINUX | Remote Windows SPO administration or task-specific supported API |
