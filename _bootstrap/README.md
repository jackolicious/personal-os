# Personal OS Bootstrap

What Claude follows to build a vault. Run `bash setup.sh` in the repo first: it copies this folder into your new vault and prints the command that starts the install.

Each phase has one job. All but the interview run as isolated subagents, which keeps the main conversation small. When the last phase is done, it offers to delete these installer files. If you said no, `bash _bootstrap/archive.sh` does it later.

---

# Bootstrap

You are setting up a Personal OS vault.

**If `setup.sh` is in the current folder, stop and follow `personal-os-bootstrap.md` instead.** That folder is the public installer, and personal notes must not go in it.

1. Read `_bootstrap/context.md` for the design.
2. **Run `_bootstrap/phases/00-interview.md` yourself, in this conversation.** A subagent cannot ask the user anything. If `_bootstrap/interview-answers.md` already exists, use it and skip the questions.
3. Run phases 1 to 8 in order, one subagent each. Wait for each to finish, confirm it in one line, and go on without asking.
4. Run `_bootstrap/phases/09-finalize.md` yourself. It checks the result and asks the user about cleanup.

Subagent prompt:
> Read `_bootstrap/interview-answers.md` for who this vault is for, then `_bootstrap/phases/[file]`, and carry out every instruction in it exactly. Write every file and directory it specifies, and fill placeholders from the interview answers. Report the files created and any errors.

| Phase | File | Builds |
|---|---|---|
| 0 | `00-interview.md` | The user's answers |
| 1 | `01-scaffold.md` | Directories and index files |
| 2 | `02-root-files.md` | Goals, focus, pillars, backlog |
| 3 | `03-claude-md.md` | The `CLAUDE.md` in each folder |
| 4 | `04-data.md` | Data files and indexes |
| 5 | `05-templates.md` | Preferences and templates |
| 6 | `06-workflows.md` | Workflow playbooks |
| 7 | `07-commands.md` | Slash commands |
| 8 | `08-automation.md` | Scripts, permissions, hooks, and the background job if the user wants it |
| 9 | `09-finalize.md` | Checks and personalization |
