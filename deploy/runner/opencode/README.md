# TaskCraft runner with OpenCode

This Compose project runs one TaskCraft runner in a container. The TaskCraft runner claims one queued agent run, invokes OpenCode with the issue and agent instructions, and exits. Docker restarts the container so the next run gets fresh OpenCode state.

The OpenCode CLI is pinned to `2.2.5`. Its cache, database, and sessions live under `/run/opencode`, a tmpfs mount. The runner registration file is kept in a separate Docker named volume at `/var/lib/taskcraft-runner`; it is not bind-mounted from a host path, and the OpenCode process runs under a different UID that cannot read the volume. A dedicated OpenCode `auth.json` seed, shared skills, and legacy agent definitions are mounted read-only. `/etc/opencode/agent` resolves to the mounted `/skills/agent` directory.

This Compose file has no TaskCraft database or data volume, host repository mount, Docker socket, or published port. TaskCraft sends a repository archive for each agent run into the runner's temporary directory. The agent's changes and concise final answer are returned to TaskCraft.

## Prepare inputs in PowerShell

Create a separate directory for the OpenCode authentication seed. Copy only an `auth.json` that OpenCode can import; do not point the bind mount at the live OpenCode data directory or an existing Docker volume. The location of `auth.json` depends on how OpenCode was installed. If the current installation stores credentials only in its SQLite database, export or create an `auth.json` seed before starting this runner.

```powershell
$compose = 'deploy/runner/opencode/compose.yaml'
$project = 'taskcraft-opencode-runner'
$authDir = Join-Path $env:LOCALAPPDATA 'TaskCraft\opencode-auth-seed'
New-Item -ItemType Directory -Force $authDir | Out-Null
Copy-Item 'C:\path\to\OpenCode\auth.json' (Join-Path $authDir 'auth.json')

$env:OPENCODE_AUTH_FILE = (Join-Path $authDir 'auth.json').Replace('\', '/')
$env:VECTORFIELD_SKILLS_ROOT = 'C:/repos/skills'
$env:OPENCODE_MODEL = 'opencode-go/deepseek-v4.1-flash'
```

Set `VECTORFIELD_SKILLS_ROOT` to the directory that contains the sibling `skills` and `agent` directories. Compose mounts only those two directories; it does not mount the parent tree. `OPENCODE_MODEL` must be a model ID in `provider/model` form that is available to this OpenCode account.

## Build and register

Building creates or updates only the local runner image. It does not start, stop, recreate, or alter existing containers, TaskCraft databases, TaskCraft data volumes, OpenCode state, or runner configuration volumes.

```powershell
docker compose -p $project -f $compose build

$server = 'http://host.docker.internal:8788' # local TaskCraft published on host port 8788
$registrationToken = Read-Host 'Paste the one-time TaskCraft runner registration token'
docker compose -p $project -f $compose run --rm --no-deps opencode-runner `
  register --server $server --token $registrationToken --name 'TaskCraft OpenCode'
Remove-Variable registrationToken
```

For a remote TaskCraft instance, use its HTTPS URL instead. From inside this container,
`localhost` refers to the runner itself; Docker Desktop's `host.docker.internal` reaches a
TaskCraft service published on the host.

Registration stores the resulting runner token in the dedicated `runner-config` named volume. It does not change TaskCraft data. The one-time registration token is supplied only to the registration command and is not stored in Compose configuration.

## Apply the TaskCraft server update

The runner scope also needs the TaskCraft server migration and UI. For the current local Compose installation, build the server image from this feature worktree, then recreate only the TaskCraft application service with the existing Compose file. The database and `/data` named volumes stay attached; the app applies migrations on startup. Keep the one-time registration step above separate from this server update.

Take a fresh TaskCraft backup immediately before upgrading. The already verified restore drill for this feature is useful evidence, but a fresh archive captures issues and attachments added since that drill.

```powershell
# Run from the TaskCraft feature worktree.
$composeFile = 'C:\repos\TaskCraft\docker-compose.yml'
$previousImage = docker inspect taskcraft-taskcraft-1 --format '{{.Image}}'
docker image tag $previousImage taskcraft:before-agent-support
docker build -t taskcraft:latest -f Dockerfile .
docker compose -p taskcraft -f $composeFile up -d --no-deps --no-build taskcraft
docker compose -p taskcraft -f $composeFile ps taskcraft
```

The last command replaces only the TaskCraft app container and briefly interrupts the web app. It does not recreate PostgreSQL, the app data volume, or the existing OpenCode containers. Keep `taskcraft:before-agent-support` for rollback; do not run `docker compose down -v`.

## Start and stop

```powershell
docker compose -p $project -f $compose up -d
docker compose -p $project -f $compose logs -f opencode-runner
```

`run --once` exits after a run or an empty poll; `restart: unless-stopped` starts a fresh process again. Stop only this runner with:

```powershell
docker compose -p $project -f $compose stop
```

Do not use `docker compose down -v` if you want to keep the runner registration. The named volume contains only its TaskCraft runner registration; the OpenCode auth seed remains in the read-only host file and OpenCode sessions are discarded when the container restarts.

## Agent setup in TaskCraft

Create or select an agent, attach it to the intended project, and choose this runner. Assigning an issue or mentioning the agent queues a run. The issue's repository integration must be configured if the agent is expected to edit source files; TaskCraft provides the temporary repository checkout to the runner.

For the Hellorobot news-only agent and recurring Task template, see
[`hellorobot-pilot.md`](hellorobot-pilot.md).
