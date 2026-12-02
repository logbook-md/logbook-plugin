# CLAUDE.md

A plugin marketplace (`.claude-plugin/marketplace.json`) with its plugins under `plugins/`.
**The repo is public**: no vault URLs, hostnames, tokens or Access ids in anything committed —
the MCP server is configured from environment variables (`plugins/logbook/.mcp.json`).

## Releasing a change

Bump `version` in **both** `plugins/<name>/.claude-plugin/plugin.json` and that plugin's entry
in `.claude-plugin/marketplace.json`. CI refuses a mismatch: the marketplace entry is what an
installed copy compares against, so a bump in only one place is an update nobody is offered.

## The skills the MCP server serves

The vault's server serves these same skills over MCP from a generated copy
(`scripts/mcp-skills.sh`, README "The same skills from the MCP server"). A skill links the
shared specs as Markdown links to `../../ENGINE.md` and `../../AUTHORING.md`, exactly so,
because the script copies the files a skill links that way into its folder; any other way to
reach outside the folder fails `tests/mcp-skills.sh`. After a skill changes, regenerate the
server's copy in the same change set.

## Trying it without installing

```sh
claude --plugin-dir ./plugins/logbook
```

loads the working tree as the plugin for one session.

## Checks

CI (`.github/workflows/lint.yml`) runs three scripts that also run locally, and need only `jq` and `perl`:

```sh
bash tests/hook.sh     # the commit hook fires, or stays silent, on each fixture command
bash tests/skills.sh   # every SKILL.md has a name matching its folder and a description
bash tests/mcp-skills.sh  # the skills as the MCP server serves them are whole on their own
```

A change to the hook's regex gets a fixture for the shape it is meant to catch.
