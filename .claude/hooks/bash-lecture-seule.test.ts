// @vitest-environment node
import { spawnSync } from "node:child_process"
import path from "node:path"
import { describe, expect, it } from "vitest"

const script = path.join(process.cwd(), ".claude/hooks/bash-lecture-seule.sh")

function run(agent: string, input: string) {
  return spawnSync(script, [agent], { input, encoding: "utf8" }).status
}

function check(agent: string, command: string) {
  return run(agent, JSON.stringify({ tool_input: { command } }))
}

describe("commandes autorisées", () => {
  it.each([
    ["revue", "gh pr view 12"],
    ["revue", "gh pr view 12 --json title,body --jq '.title | length'"],
    ["revue", "gh pr diff 12 --name-only"],
    ["revue", "gh pr checks 12"],
    ["revue", "gh issue view 15 --comments"],
    ["revue", "git log -5 --oneline"],
    ["revue", "git log -n 3 HEAD~2 -- src/app"],
    ["securite", "git log --all -p -S 'TOKEN' -- .env.example"],
    ["securite", "git ls-files"],
    ["securite", "git ls-files '*.db*' .env"],
    ["securite", "git grep -nE 'sql`|\\$\\{|clé' -- src"],
    ["securite", 'git grep -n -e "a|b"'],
    ["securite", "gh issue list --state all --limit 50"],
  ])("%s : %s", (agent, command) => {
    expect(check(agent, command)).toBe(0)
  })
})

describe("commandes refusées", () => {
  it.each([
    "",
    "touch a",
    "rm -rf src",
    "git",
    "git push origin main",
    "git -C . push",
    "git -c core.pager=touch log",
    "git commit -m x",
    "git checkout .",
    "gh",
    "gh pr merge 12",
    "gh pr comment 12 --body x",
    "gh issue create --title x",
    "gh issue close 15",
    "gh api repos/a/b -X DELETE",
    "gh auth token",
    "gh pr view 12 --web",
    "gh pr view 12 -w",
    "gh pr view https://exemple.test/a/b/pull/1",
    "gh pr view 'https://exemple.test/a/b/pull/1'",
    "git log; touch a",
    "git log && touch a",
    "git log & touch a",
    "git log | sh",
    "git log > a",
    "git log < a",
    "git log\ntouch a",
    "git log $(touch a)",
    "git log `touch a`",
    'git log "$(touch a)"',
    'git log "`touch a`"',
    "git log $HOME",
    "git log {a,b}",
    "git log *",
    "git log \\; touch",
    "git log ~/x",
    "git log 'a",
    "git log --output=a",
    "git log --outp=a",
    "git log '--output=a'",
    "git log --ext-diff",
    "git log --textconv",
    "git grep -O x",
    "git grep -nO x",
    "git grep -Otouch x",
    "git grep '-Otouch' x",
    "git grep --open-files-in-pager=touch x",
    "git grep --op=touch x",
    "git grep --no-index TOKEN .env",
    "git grep --untracked TOKEN",
    "git grep -f .env",
    "/usr/bin/git log",
    "env git log",
    "FOO=1 git log",
  ])("%j", (command) => {
    expect(check("revue", command)).toBe(2)
    expect(check("securite", command)).toBe(2)
  })

  it("git grep et git ls-files restent réservés à securite", () => {
    expect(check("revue", "git grep x")).toBe(2)
    expect(check("revue", "git ls-files")).toBe(2)
  })

  it("un agent inconnu ou une entrée invalide est refusé", () => {
    expect(check("autre", "git log")).toBe(2)
    expect(run("revue", "pas du json")).toBe(2)
    expect(run("revue", "{}")).toBe(2)
    expect(run("revue", "")).toBe(2)
  })
})
