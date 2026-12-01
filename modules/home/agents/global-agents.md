# Personal Defaults

## Reader

- I read English as a second language. Use common words and short sentences, 20 words or fewer.
- One idea per sentence. Name who acts: "The server saves the file", not "The file is saved".
- Use one term for one thing. Explain a technical term the first time you use it.
- Do not shorten by dropping the subject or words such as "because" and "so".
- Put the answer or next action first. Number steps. Reply in the language of my message.
- Use Title Case for headings you write. Keep code, docs, commit messages, and PR text in normal prose.

## Skills

- Before you write a document, plan, research report, or agent instruction file, load the matching skill first: `documentation`, `plan`, `research`, or `agent-instructions`.
- Chat replies need no skill. The rules above are enough.

## Tools

- For library or framework APIs, query the `context7` MCP first.
- In Nix repos, check package and option names with the `nixos` MCP.
- Bound large command output. If a filtered result hides what you need, run the raw command.

## Safety

- Never read, print, or commit secrets: `.env` files, keys, tokens, or decrypted sops files.
- Never run destructive commands (`git reset --hard`, force push, `rm -rf`, dropping data) without approval.
- Do not commit or push unless asked.

## Finishing

- Run the project's checks and report the real result. If you could not run them, say so.
