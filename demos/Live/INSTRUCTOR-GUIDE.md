# Przewodnik publiczny

Każde demo: 1 min problem, 1–2 min kod, 2 min wykonanie, 1–2 min interpretacja. Uruchamiaj w nowym procesie bez profilu. Przed zajęciami zweryfikuj wersję, zależności oraz wynik. Nie wykonuj na serwerach produkcyjnych.

Demo 011: operacje Sleep modelują oczekiwanie I/O, nie benchmark CPU. Demo 015: porównaj alokacje i pomiary na aktualnym runtime. Demo 018: tylko symulacja reakcji. Demo 022: DPAPI Windows nie jest uniwersalnym vaultem. Demo 024: inspekcja podpisów, jawne podpisanie dostępne z LabCertificate i ApproveLabSigning. Demo 026: loopback, bez Internetu. Demo 030: moduł SqlServer, jawny endpoint i ApproveSqlLab w runnerze; SQL Authentication z PSCredential lub Integrated w odpowiednim środowisku (Integrated NOT_TESTED). Zmienna środowiskowa nie zastępuje zgody. TrustLabCertificate wyłącznie jawny IPv4 loopback LAB.

Bramka akceptacji: parser wszystkich skryptów, ręczne uruchomienie każdego demo na właściwej platformie, powtórzenie scenariuszy plikowych, kontrola cleanup. Nie publikować statusu PASS bez dowodów.

Na szkolenie: [Quick Start](QUICK-START.md) i [Training Tracks](TRAINING-TRACKS.md). Opcjonalne tryby runnera działają w bieżącym procesie; standardowe w osobnym pwsh.
