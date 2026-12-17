# Isolated IBM MQ developer lab

IBMMQ-02 — preview, not production. Use Docker Desktop in Linux container mode, only on an authorized developer machine. Read the [IBM developer container license and instructions](https://www.ibm.com/docs/en/ibm-mq/9.4.x?topic=reference-mq-advanced-developers-container-image) and [developer defaults](https://github.com/ibm-messaging/mq-container/blob/master/docs/developer-config.md). Image tag is pinned to 9.4.5.1-r1; verify platform, image provenance and digest for reproducibility. No redistribution.

## Setup

Create two different strong lab-only passwords in two private UTF-8 no-BOM text files without trailing newline, outside Git, protected by your OS ACL. Do not write real passwords or paste them in logs. Compose file-backed secrets contain plaintext at rest; they are not a production secret manager.

In PowerShell (replace secret file paths with your own):
```powershell
$env:IBMMQ_APP_SECRET_FILE = 'C:/SQLManiak/Private/mqAppPassword.txt'
$env:IBMMQ_ADMIN_SECRET_FILE = 'C:/SQLManiak/Private/mqAdminPassword.txt'
# Set only if you have read and personally accept the IBM license:
$env:IBMMQ_LICENSE_ACCEPTANCE = 'accept'
$Compose = './toolkit/SQLManiak.IBMMQ/Lab/compose.yaml'

docker compose -f $Compose config --quiet
docker compose -f $Compose up -d
docker compose -f $Compose ps
docker compose -f $Compose exec -T mq dspmq
```

Check that SQLMANIAK.QM is running; startup can take several minutes. Only TCP 15444 is published on literal 127.0.0.1. Do not bind it to other interfaces; do not disable CHLAUTH/CONNAUTH. No MQ web port is published. Stop if the port is occupied; do not stop unrelated containers. Never use a production credential.

## Live probe

After the approved DLL is present (IBMMQ-01), run from repository root in a fresh process. Enter lab app password when prompted:
```powershell
$DllPath = 'C:\SQLManiak\Lab\IBMMQ\9.4.5.1\Package\lib\net8.0\amqmdnetstd.dll'
$ApprovedHash = '7710A8D8F23AD7C203388E0FC02B47697BB472B073F0C621D9CAF19D547F70AB'
# Compare against the approved client artifact, not an arbitrary DLL.
pwsh -NoProfile -File ./toolkit/SQLManiak.IBMMQ/Tests/Test-IBMMQConnectionLive.ps1 `
    -LiteralPath $DllPath -ExpectedSHA256 $ApprovedHash
```

Probe attempts a successful MQ connect/disconnect and a single wrong-password connection (expected MQRC 2035); no queue is opened and no messages are sent. If permissions, library dependencies or authentication configuration differ, report the sanitized reason code; do not bypass authentication. TLS and hard timeout are not verified by this lab. Managed .NET connection/disconnection may block per client behavior; run only in a dedicated process, terminate it if unresponsive and inspect broker log locally. Keep credentials and raw paths/logs out of public GitHub.

## Cleanup

```powershell
docker compose -f $Compose down
# Optional destructive cleanup of this disposable lab only:
# docker compose -f $Compose down --volumes
Remove-Item Env:\IBMMQ_APP_SECRET_FILE,Env:\IBMMQ_ADMIN_SECRET_FILE,Env:\IBMMQ_LICENSE_ACCEPTANCE -ErrorAction SilentlyContinue
```

Remove temporary secret files after stopping the lab if no longer needed, using your approved procedure. Do not remove any unrelated container or volume.
