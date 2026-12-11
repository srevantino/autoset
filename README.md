# autoset

Public loader for [autoSett](https://github.com/srevantino/autoSett) (private repo — the
actual script + `apps\` installers). This repo has nothing sensitive in it: no token, no
client details, no installer names — just a function definition. Nothing runs until you
call `Install-AutoSett` yourself, token last, same shape as the usual `irm url | iex` scripts:

```powershell
irm https://raw.githubusercontent.com/srevantino/autoset/main/install.ps1|iex;Install-AutoSett '<PASTE_TOKEN_HERE>'
```

Unattended / Clark-style:

```powershell
irm https://raw.githubusercontent.com/srevantino/autoset/main/install.ps1|iex;Install-AutoSett '<PASTE_TOKEN_HERE>' -Unattended
```

Same params as before: `-Section1`, `-Apps`, `-Section2`, `-ResetState`, `-ConfigPath <path>`,
`-LogPath <path>`, `-StatePath <path>`.

Get the token from the setup steps in [srevantino/autoSett's README](https://github.com/srevantino/autoSett#readme)
(fine-grained PAT, read-only, scoped to that one repo).

## Why two repos

- This one (`autoset`) is **public** so `irm` can fetch it with no auth — that's what lets
  the token sit at the end of the command instead of needing to be set before the fetch.
- [`autoSett`](https://github.com/srevantino/autoSett) stays **private** — it has the real
  script and the `apps\` installers, and needs the token to read.

`Install-AutoSett` downloads the private repo to `C:\Setup\autoSett\` using the token you
give it, drops the token from its own scope right after, and launches `autoSett.ps1` from
there for real (not in-memory — autoSett relaunches itself elevated via `-File`, which needs
a real path on disk).
