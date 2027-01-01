# Personal OS Bootstrap

`setup.sh` runs `write-files.py`, which copies every file the phases define into a new vault, exactly as written. Claude then does the part that needs judgment: the interview, and filling in what is personal.

To change what gets installed, edit the block in the phase that defines it. `phases/` also explains why each piece exists.

| Phase | Defines |
|---|---|
| `00-interview.md` | The questions |
| `01-scaffold.md` | Directories and index files |
| `02-root-files.md` | Goals, focus, pillars, backlog |
| `03-claude-md.md` | The `CLAUDE.md` in each folder |
| `04-data.md` | Data files and indexes |
| `05-templates.md` | Preferences, rosters and templates |
| `06-workflows.md` | Workflow playbooks |
| `07-commands.md` | Slash commands |
| `08-automation.md` | Scripts, permissions, hooks and the background job |
| `09-finalize.md` | Checks and personalization |

---

# Bootstrap

You are finishing a Personal OS vault. `setup.sh` has already written its files. Do not rewrite them or read phases 1 to 8.

**If `setup.sh` is in the current folder, stop and follow `personal-os-bootstrap.md` instead.** That folder is the public installer, and personal notes must not go in it.

1. **Interview.** Follow `_bootstrap/phases/00-interview.md` yourself, in this conversation. If `_bootstrap/interview-answers.md` already exists, use it and skip the questions.
2. **Personalize.** Fill these in from the answers. Leave a placeholder where you have no answer. Never invent a fact.
   - `CLAUDE.md`: name, role, company, start date, and the Team table
   - `PILLARS.md`: one section per pillar. Draft the description and keywords from the pillar names and the rest of the answers, and tell the user you drafted them
   - `People/team.md`: one entry per direct report, in the entry format from `People/CLAUDE.md`. Leave `Last contact` and handles blank
   - `profile/preferences/`: `briefing.md` (email, coaching tone), `writing-style.md`, `1on1.md`, `knowledge.md`, and the first section of `synthesis.md` (from Q5 and Q6)
   - `_system/data/memory-config.json`: the answer to Q8
   - `_system/data/synthesis-log.json`: set `start_date` to today
   - Replace any `[DATE]` left in the files you touched with today's date
   - Leave `GOALS.md` and the focus in `HEARTBEAT.md` for the user, and say so at the end
3. **Background job.** If the answer to Q9 was yes, run `bash _system/scripts/automation.sh on`. Otherwise do not.
4. **Check.** Follow `_bootstrap/phases/09-finalize.md` yourself. It asks the user about cleanup.
5. **Hand over.** Tell the user the three things worth doing first: put one meeting transcript in `Inbox/` and run `/personal-os-process-inbox`, write their goals in `GOALS.md`, and set the focus in `HEARTBEAT.md`.
