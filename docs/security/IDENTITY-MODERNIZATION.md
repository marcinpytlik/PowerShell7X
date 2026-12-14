# Identity Modernization — 01D.2

## Model tożsamości

| Scenariusz | Tożsamość | Autoryzacja | Warunek |
|---|---|---|---|
| Lokalne ćwiczenia | Zwykły użytkownik | ACL katalogu labu | Bez podwyższenia domyślnie |
| AD | Delegowany operator | Dedykowany OU i konkretne operacje | Test odmowy poza zakresem |
| WinRM | Konto domenowe lub jawnie zatwierdzona alternatywa | ACL endpointu, JEA w odpowiednim labie | Weryfikacja rzeczywistego mechanizmu uwierzytelnienia |
| SSH | Konto i zatwierdzony klucz | Uprawnienia systemowe | Weryfikacja host key; nie utożsamiać z JEA |
| Azure interaktywnie | Użytkownik Entra + MFA | Azure RBAC w zakresie zasobu | Jawny tenant/subscription |
| Graph interaktywnie | Użytkownik Entra + MFA | Delegated scopes oraz uprawnienia użytkownika | Minimalne scopes per operacja |
| Azure/Graph automation | Managed identity, federacja lub SP z certyfikatem jeśli wspierane | RBAC lub application permissions zależnie od API | Owner, lifecycle, no standing broad privilege |
| Zadanie Windows | Dedykowana tożsamość zadania; gMSA tylko gdy wspierane | ACL, prawa logowania i zasoby | Bez hasła w skrypcie |

## Przepływ i decyzje

1. Ustal cel, docelowy zasób i dozwoloną operację.
2. Wybierz tożsamość ludzką lub workload.
3. Oddziel uwierzytelnienie od autoryzacji: Kerberos/SSH/OAuth nie nadają praw do operacji.
4. Sprawdź kontekst, przydziel minimum uprawnień, wykonaj read-only preflight i zatwierdzone działanie.
5. Zweryfikuj wynik, zamknij sesje, usuń tymczasowe uprawnienia i zachowaj zredagowany audyt.

### Double hop

A (operator) -> B (endpoint) -> C (zasób). Oddziel tożsamość połączenia A–B od tożsamości dostępu B–C. Nie zakładaj automatycznej delegacji. KCD/RBCD mają ograniczenia dla kolejnego połączenia WinRM; dobór rozwiązania zależy od protokołu C, nie tylko od domeny. Nie włączamy unconstrained delegation. JEA z odpowiednią tożsamością wykonawczą jest osobnym modelem, nie uniwersalną delegacją użytkownika.

### Granice

SecretStore to lokalny vault użytkownika, a SecretManagement to warstwa integracyjna. Nie obiecujemy bezpieczeństwa sekretu po przejęciu procesu. Współdzielone konta administracyjne nie są standardem kursu. Graph delegated i application permissions są rozłączne modele tokenów; szczegółowe scope/role i dostępność MFA/PIM zależą od operacji, licencji i tenant policy. Phase 01E zweryfikuje je przed tworzeniem ćwiczeń. Nie wprowadzano konfiguracji AD, Azure ani Entra.

Źródła: [WinRM](https://learn.microsoft.com/en-us/powershell/scripting/security/remoting/winrm-security?source=recommendations&view=powershell-7.5), [Second hop](https://learn.microsoft.com/en-us/powershell/scripting/security/remoting/ps-remoting-second-hop?view=powershell-7.6), [SSH](https://learn.microsoft.com/en-us/powershell/scripting/security/remoting/ssh-remoting-in-powershell?view=powershell-7.5), [Azure identity](https://learn.microsoft.com/en-us/azure/security/fundamentals/identity-management-best-practices), [Workload identity](https://learn.microsoft.com/entra/fundamentals/zero-trust-protect-engineering-systems), [SecretManagement](https://learn.microsoft.com/powershell/utility-modules/secretmanagement/overview).
