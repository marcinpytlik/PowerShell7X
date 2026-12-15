# SPN-02 — Inventory & delegation

## Scope

Wersja modułu 0.2.0. Zachowuje parser v1, dodaje snapshot v2. Samodzielny toolkit, zero operacji zapisu. Adapter live jest uruchamiany wyłącznie w parametrze Live; wejście OfflineRecord nie importuje RSAT. Projekt używa Get-ADObject z równaniem LDAP dla jawnego sAMAccountName; filtr jest escapowany; ograniczenie 2 wyników dla pojedynczej nazwy (wykrywanie niejednoznaczności), maksymalnie 100 wskazanych kont. Nie ma wyszukiwania wildcard, automatycznego wykrywania DC, używania innych poświadczeń, skanu GC ani lasu. Brak prób DNS/TCP poza połączeniem AD wymaganym przez cmdlet.

## Funkcje

- Get-SqlManiakSpnInventory: parametry Live Account, Server, SearchBase; Offline InputObject (obiekty z właściwościami AD, syntetyczne fixtures lub jawnie przekazane dane). Zwraca snapshot na konto/rekord, nie surowy rekord AD.
- Get-SqlManiakDelegationState: projekcja snapshotów, nie wykonuje kolejnego odczytu sieciowego.
- Get-SqlManiakSpnDuplicate: podsumowanie i kandydaci kolizji z przekazanych snapshotów, porównanie OrdinalIgnoreCase dokładnego tekstu SPN, różne GUID. Powtórzenie snapshotu lub SPN tego samego właściciela nie tworzy duplikatu. Nie wykonuje domain-wide search. Dane historyczne lub z różnych DC mogą tworzyć kandydatów wymagających potwierdzenia.

## Snapshot v2

Source (ActiveDirectory/OfflineRecord), ObservedUtc (czas projekcji UTC), Server, SearchBase, RequestedAccount, ReadStatus (Observed/Partial/Unknown/Error), Reason (np. NoVisibleMatch, AmbiguousMatch, AccessDenied, DirectoryReadFailed, MissingOrInvalidObjectGuid), ObjectGuid, DistinguishedName, SamAccountName, ObjectClass, SpnReadStatus (ValuesReturned/NotReturnedOrEmpty/Unknown), Spns (parser v1), Delegation.

Observed oznacza zwrócony obiekt, nie kompletny odczyt wszystkich atrybutów. ValuesReturned oznacza widoczne wartości; nie gwarantuje kompletności wielowartościowego atrybutu (ACL, range retrieval). Nie zwrócono wartości lub pusta lista: NotReturnedOrEmpty, nigdy wniosek o braku konfiguracji. ReadStatus Error jest rozróżniony od NoVisibleMatch, kategoria AccessDenied zależy od raportowania dostawcy. Brak GUID -> Partial i wyłączenie z porównania właścicieli.

Delegation:
- UacStatus Observed/Unknown; flags TrustedForDelegation (0x80000), TrustedToAuthForDelegation (0x1000000), AccountNotDelegated (0x100000); null przy braku poprawnego UAC (nie false).
- KcdStatus ValuesReturned/NotReturnedOrEmpty/Unknown; AllowedToDelegateTo = zwrócone SPN, nie wniosek o autoryzacji.
- RbcdTargetStatus DescriptorReturned/NotReturnedOrEmpty/Unknown; tylko wskazany obiekt docelowy. Deskryptor nie jest zwracany ani analizowany; brak deskryptora w odczycie nie dowodzi braku RBCD. Nie oceniono efektywnych ACL ani Protected Users.

Summary: Scope=SuppliedSnapshotsOnly, DomainWideCompleteness=NotAssessed, SnapshotCount, UnverifiedSnapshotCount (błędny/częściowy odczyt lub brak widocznych SPN), DuplicateCount, Findings (ObservedDuplicateCandidate, właściciele). Nie służy do zatwierdzania usunięcia SPN.

## Źródła

- https://learn.microsoft.com/en-us/powershell/module/activedirectory/get-adobject
- https://learn.microsoft.com/en-us/windows/win32/adschema/a-msds-allowedtodelegateto
- https://learn.microsoft.com/en-us/windows/win32/adschema/a-msds-allowedtoactonbehalfofotheridentity
- https://learn.microsoft.com/en-us/troubleshoot/windows-server/active-directory/useraccountcontrol-manipulate-account-properties
