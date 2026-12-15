# SPN-04 — Classification engine

## Granica bezpieczeństwa
Get-SqlManiakSpnClassification działa offline na Evidence v3 z SPN-03 i jawnie przekazanych recenzjach. Nie wykonuje połączeń, zmian AD, nie generuje komend usuwających i nie udziela zgody na zmianę. Każdy wynik ma AdModificationAuthorized=False. REMOVE-CANDIDATE oznacza rekomendację do niezależnego rozpatrzenia przez AD, nie zatwierdzenie. Referencje są oświadczeniem operatora wymagającym niezależnej weryfikacji, nie są odczytywane/uwierzytelniane przez moduł.

## Review
Jedna recenzja na parę poprawny GUID właściciela + dokładny RawSpn (OrdinalIgnoreCase). Wielokrotne pasujące recenzje powodują INVESTIGATE, brak automatycznego wyboru ostatniej. Review zawiera:
- AccountGuid, RawSpn, ServiceState (Active/Retired/Unknown), Reviewer (identyfikator recenzenta),
- ReviewedUtc (tekst ISO8601 z czasem i jawnie UTC: Z lub +00:00; JSON import -DateKind String), OwnerConfirmed (Boolean true), OwnerConfirmationReference, ServiceEvidenceReference.
- Retired dodatkowo: DependencyEvidenceReference, AliasesChecked, ClusterDependenciesChecked, ConsumersChecked, DuplicateOwnershipChecked (wszystkie Boolean true).
- ResidualInfrastructureExplanation wymagane przy jakiejkolwiek pozytywnej obserwacji DNS/ADComputer/TCP, gdy ServiceState=Retired (np. aktywna infrastruktura współdzielona). Sam tekst jest oświadczeniem, nie dowodem.
- Referencje to niepuste ciągi wskazujące lokalny dowód, nie dane uwierzytelniające ani pełna treść dokumentów.

Ocena wg AsOfUtc domyślnie bieżący UTC, MaxReviewAgeDays domyślnie 30 (1–365), jawna polityka narzędzia. Recenzje przyszłe, niepoprawne i starsze niż limit nie prowadzą do KEEP/REMOVE-CANDIDATE. AsOfUtc do powtarzalnych testów i historycznych analiz; w pracy produkcyjnej bieżący czas. Nie potwierdzamy samodzielnie autentyczności ani aktualności obserwacji źródłowych.

## Reguły w kolejności
1. Brak poprawnego GUID / niepełny snapshot => INVESTIGATE; unsupported SPN => INVESTIGATE.
2. Jeśli jawna DuplicateSummary SPN-02 zawiera kandydata kolizji dla RawSpn => INVESTIGATE, nawet przy recenzji. Zakres summary: SuppliedSnapshotsOnly. Brak wyniku nie dowodzi globalnej unikatowości; przy Retired potrzebne jest niezależnie udokumentowane sprawdzenie własności.
3. Brak/dwie+ pasujące recenzje, błędna/nieświeża data, brak recenzenta lub zgody właściciela => INVESTIGATE.
4. Active + referencja dowodu użycia => KEEP.
5. Retired + wymagane referencje + wszystkie wymagane flagi rzeczywistego Boolean (ciąg "true" nie wystarcza) + wyjaśnienie pozytywnej obserwacji, jeśli występuje => REMOVE-CANDIDATE.
6. Inne => INVESTIGATE, z ReasonCode.

Wynik v4: EvaluatedUtc, MaxReviewAgeDays, AccountGuid, RawSpn, HostName, Port, ParseStatus, SnapshotReadStatus, EvidenceCount, Observations, PositiveInfrastructureObserved, DuplicateSummarySupplied, Decision, ReasonCode, Review (wybrane referencje i ReviewedUtc), AdModificationAuthorized=False, RequiresIndependentAdApproval. Jeden wynik na wiersz Evidence, bez usuwania powtórzeń. Nie klasyfikujemy samej dostępności DNS/AD/TCP jako użycia lub wycofania SPN. Nie proponujemy żadnych zmian automatyką.
