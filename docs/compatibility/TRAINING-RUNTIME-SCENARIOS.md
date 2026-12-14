# Phase 01C.4c — Selected Training Runtime Scenarios

Scope reduced to 24 teaching scenarios. This is a declarative plan, not an executable registry or an authorization. Each scenario has a fixture description, assertion identifier, expected result, target profiles, timeout and route. LOCAL means a candidate for a controlled local fixture; PLATFORM_LAB requires separate review and suitable lab resources. All are DENIED, NOT_TESTED, network DENIED. Source keys link a primary inventory identity where confirmed; null means a teaching extension, not a claim about the inventory. Multi-command scenarios will need explicit binding of every command in 4d. The plan is intentionally not accepted by the synthetic-only 4a runtime contract. No arbitrary scripts, production access, package installation, or policy changes. Azure, Graph, REST and remote execution are deferred to dedicated labs. In 4d implement only reviewed bounded fixtures and keep unsupported cases blocked. 4e collects actual platform results; 4f reports scope and limitations.

| ID | Topic | Route | Target profiles |
|---|---|---|---|
| RT01 | Date and time | LOCAL | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT02 | Time intervals | LOCAL | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT03 | Random numbers | LOCAL | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT04 | JSON serialization | LOCAL | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT05 | CSV serialization | LOCAL | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT06 | CliXML export | LOCAL | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT07 | CSV round trip | LOCAL | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT08 | Filesystem navigation | LOCAL | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT09 | Create test directory | LOCAL | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT10 | Rename test file | LOCAL | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT11 | Read fixture content | LOCAL | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT12 | Write fixture output | LOCAL | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT13 | Aliases | LOCAL | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT14 | Variables and scope | LOCAL | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT15 | Object inspection | LOCAL | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT16 | Processes | LOCAL | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT17 | Services | PLATFORM_LAB | WINPS51, PS76_WINDOWS |
| RT18 | Pipeline | LOCAL | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT19 | WMI versus CIM | PLATFORM_LAB | WINPS51, PS76_WINDOWS |
| RT20 | Windows event logs | PLATFORM_LAB | WINPS51, PS76_WINDOWS |
| RT21 | Execution policy | PLATFORM_LAB | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT22 | Background jobs | PLATFORM_LAB | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT23 | Module import and versions | PLATFORM_LAB | WINPS51, PS76_WINDOWS, PS76_LINUX |
| RT24 | Error handling | LOCAL | WINPS51, PS76_WINDOWS, PS76_LINUX |
