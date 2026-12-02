#!/usr/bin/env bash
# The skills as the MCP server serves them (scripts/mcp-skills.sh) are whole on
# their own: every skill of the plugin is there, each under a folder named as its
# frontmatter says (SEP-2640 refuses a skill whose last URI segment differs from
# its name), and every file a SKILL.md links to sits inside that skill's folder.
#
#   bash tests/mcp-skills.sh

set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
failed=0

bash "$here/../scripts/mcp-skills.sh" "$out/skills" || exit 1

expected="$(find "$here/../plugins/logbook/skills" -mindepth 1 -maxdepth 1 -type d | wc -l)"
written="$(find "$out/skills" -mindepth 1 -maxdepth 1 -type d | wc -l)"
if [[ "$expected" -ne "$written" ]]; then
  echo "FAIL  $written skills written, the plugin has $expected"
  failed=$((failed + 1))
fi

for skill in "$out"/skills/*/SKILL.md; do
  dir="$(dirname "$skill")"
  rel="${skill#"$out"/}"
  name="$(sed -n '2,/^---$/s/^name:[[:space:]]*//p' "$skill" | head -n 1)"
  if [[ "$name" != "$(basename "$dir")" ]]; then
    echo "FAIL  $rel: name '$name' does not match its folder"
    failed=$((failed + 1))
  fi
  while read -r link; do
    [[ -z "$link" ]] && continue
    if [[ ! -f "$dir/$link" ]]; then
      echo "FAIL  $rel links to $link, which is not in the skill"
      failed=$((failed + 1))
    fi
  done < <(grep -oE '\]\([^)#:]+\.md\)' "$skill" | sed -E 's/^\]\((.*)\)$/\1/')
  [[ $failed -eq 0 ]] && echo "ok    $rel"
done

[[ $failed -eq 0 ]]
