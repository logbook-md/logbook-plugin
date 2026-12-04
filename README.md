# logbook-plugin

Claude Code plugins for [Logbook](https://github.com/logbook-md) vaults, published as a
plugin marketplace.

| Plugin | What it does |
| --- | --- |
| `logbook` | Captures work as immutable notes, synthesizes them into a cross-linked wiki, authors guides, runbooks, documents and code walkthroughs, and keeps a per-repo board of pending work — all through the vault's MCP server. |

## Install

```sh
claude plugin marketplace add logbook-md/logbook-plugin
claude plugin install logbook@logbook
```

The plugin registers the vault's MCP server itself, as `logbook-mcp`, from these environment
variables.
Set them where Claude Code will see them (a shell profile, or `env` in
`~/.claude/settings.json`) before starting a session:

| Variable | Value |
| --- | --- |
| `LOGBOOK_MCP_URL` | The server's MCP endpoint, e.g. `https://logbook.example.com/mcp` |
| `LOGBOOK_CF_ACCESS_CLIENT_ID` | Cloudflare Access service-token id, when the server sits behind Access |
| `LOGBOOK_CF_ACCESS_CLIENT_SECRET` | Its secret |
| `LOGBOOK_TOKEN` | An API token from the server (`lbk_…`), for a server that signs people in itself |

The Access variables and `LOGBOOK_TOKEN` may be left unset when the server does not need them. Without
`LOGBOOK_MCP_URL` the server fails to connect and every skill stops and says so — none of them
writes anywhere else.

### A server with accounts

A Logbook service with accounts knows who you are in one of two ways.

**Behind Cloudflare Access with managed OAuth**, it needs no token. Set only `LOGBOOK_MCP_URL`
and leave the other variables unset: the first call answers with Access's sign-in, Claude Code
opens the browser, and the session stays signed in as you.

**Signing people in through its own OpenID provider**, the plugin uses an API token, since such
a provider usually lets no app register itself and Claude Code would have no client to sign in
as. Whoever runs the server makes one for you:

```sh
logmd token create --owner <your-email> --vault <slug> --role editor --name "claude code"
```

It prints the token once. Set it as `LOGBOOK_TOKEN`; the plugin sends it as `X-Logbook-Token`,
which leaves `Authorization` to Claude Code. A token acts for you in that one vault, never with
more than your own role there, until `logmd token revoke` ends it.

Either way `/mcp` reaches your default vault (a token's: its own); another vault you belong to
is `/v/<slug>/mcp`, which a second entry in `claude mcp add` can point at. A viewer of a vault
sees only the read tools.

The Access variables stay for automations behind Access that cannot open a browser: a service
token registered on the server (`logmd token register`) is held to one vault and one role.

Updates arrive with `claude plugin marketplace update logbook`. An install from before 0.14
gets none until it follows [the move from `logmd`](#moving-from-the-logmd-marketplace).

## Moving from the `logmd` marketplace

Every install before 0.14 is registered under the marketplace `logmd` and reads `LOGMD_*`
variables. From 0.14 both are `logbook`, the old names are no longer read, and such an install
does not follow on its own:

1. Export the new names **beside** the old ones, with the same values: `LOGBOOK_MCP_URL`,
   `LOGBOOK_CF_ACCESS_CLIENT_ID` and `LOGBOOK_CF_ACCESS_CLIENT_SECRET`. The installed copy
   keeps reading `LOGMD_*` until it is replaced, and 0.14 reads only `LOGBOOK_*` — with only
   the old names set it cannot reach the server, and with only `LOGBOOK_MCP_URL` renamed it
   sends empty Access headers.
2. Swap the marketplace:

   ```sh
   claude plugin uninstall logbook@logmd
   claude plugin marketplace remove logmd
   claude plugin marketplace add logbook-md/logbook-plugin
   claude plugin install logbook@logbook
   ```

3. Remove any `logbook@logmd` left in `enabledPlugins`, and any `logmd` in
   `extraKnownMarketplaces`, from `~/.claude/settings.json` and from a project's
   `.claude/settings.json` or `.claude/settings.local.json` — either one brings the old copy
   back.
4. Drop the `LOGMD_*` exports.

An install on 0.12 or earlier has one more step. Up to 0.12 the server was registered as
`logmd`; from 0.13 its tools are `mcp__logbook-mcp__*`, so a permission rule or instruction
that names `mcp__logmd__*` needs the new prefix.

## What is in `logbook`

Invoked as `/logbook:<skill>`:

| Skill | Writes to | Job |
| --- | --- | --- |
| `entry` | `entries/` | One immutable note per unit of work. A `PostToolUse` hook suggests it after every `git commit`. |
| `task` | `tasks/<repo>` | Capture, list and close pending work, anchored to the code it is about. |
| `quick` | The quick notes | Jot a to-do or a passing thought on the pad the app keeps in a floating window; read it back, check tasks off. Needs a server with `quick_notes`. |
| `ingest` | `wiki/` | Synthesize new notes into cross-linked pages. |
| `query` | — | Answer from the wiki, filing what is worth keeping. |
| `lint` | — | Report rot: conformance, dead links, orphans, contradictions. |
| `guide` | `guides/` | A reference built from the tool itself. |
| `runbook` | `runbooks/` | An ordered procedure with verification and undo. |
| `document` | `docs/` | The long form: design, architecture, analysis. |
| `walkthrough` | `flows/` | One process traced through the code, every diagram node anchored to `file:line`. |
| `template` | `<folder>/.ok/templates/` | A reusable note shape — or a whole project's, with stages — from the vault's conventions and how the practice does that kind of note. |
| `run` | The note it runs | Do the job a note describes (a feature or PR review from a template), recording each run back in the note. |
| `okf` | — | The Open Knowledge Format rules the others write to. |

`ENGINE.md` and `AUTHORING.md` at the plugin root are the specs the skills share. The vault's
own `wiki/CLAUDE.md` outranks both.

## The same skills from the MCP server

The vault's MCP server also serves these skills itself, through Skills over MCP (the MCP
extension `io.modelcontextprotocol/skills`, SEP-2640). An agent that connects to the server
and supports the extension finds them without installing this plugin, and they update with
the server: Claude Code from 2.1.331 offers them as `/<server>:<skill>`, a claude.ai connector
as `claude_ai_<connector>:<skill>`.

The server carries a generated copy, written by `scripts/mcp-skills.sh`: each skill with its own
copy of the `ENGINE.md`/`AUTHORING.md` it links to under `references/`, since a skill served over
MCP reads nothing outside its folder, and with `/logbook:<skill>` written as "the `<skill>`
skill". After changing a skill, regenerate that copy in a checkout of the server beside this
one, and commit it there:

```sh
bash scripts/mcp-skills.sh ../logbook-server/crates/logmd-mcp/skills
```

This plugin keeps its own skills, because Skills over MCP does not reach everywhere yet (cloud
sessions, `claude -p` and the Agent SDK go without), and its hook names them. So the server it
registers would not offer the same skills twice, its `.mcp.json` sends `X-Logbook-Skills: off`,
and the server lists no skills on that connection.
