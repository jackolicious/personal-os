# Personal OS

**Your AI's memory should belong to you.**

Personal OS is a memory layer in plain markdown, with the tools a busy professional needs on top. It learns from your meetings, your notes and the Claude conversations you choose. It keeps track of what is true now, who you owe, and where each project stands.

The files are yours. Read them in any editor, search them, back them up, and take them with you when you change tools.

[See a sample briefing](examples/daily-briefing.md) · [Install](#install) · [What leaves your Mac](#privacy-and-cost)

## How it works

| What goes in | What it becomes |
|---|---|
| Meeting transcripts | Summaries, commitments with owners and dates, a current profile of each person |
| Claude conversations | Decisions with their reasons, your opinions, corrections to how your AI works |
| PDFs, links and notes | Annotated sources you can cite |
| All of it, over time | A wiki that says what is true now, and a page per project that says where it stands |

**Memory that stays true.** When something changes, the page is rewritten and the old statement moves to a dated `History`. Each statement cites the meeting, file or conversation it came from. Original sources are never edited.

**Projects you can pick up cold.** Each project page holds the outcome, where it stands, what is next and what was decided. Meetings and Claude sessions update it, so a new session starts where the last one stopped.

**One task list.** `TASKS.md` is plain checkboxes, so you can edit it in any app. Commitments from meetings and Claude sessions land there, and guesses wait under Suggested until you take them or they expire.

**Corrections that stick.** When you correct your AI, it proposes a fix to the setting or workflow that caused the mistake, and waits for your yes.

## What you can ask for

| Command | What you get |
|---|---|
| `/personal-os-daily-briefing` | What needs you today: overdue commitments, people you have lost touch with, one recommendation |
| `/personal-os-1on1-prep [name]` | Open commitments, recent sessions, and a question you have not asked yet |
| `/personal-os-meeting-prep` | A prep page for each of today's meetings |
| `/personal-os-week-ahead` | The next seven days, with prep and focus time |
| `/personal-os-tasks [filter]` | Your one task list: yours, what others owe you, and suggestions |
| `/personal-os-query [question]` | An answer from your own files, with sources |
| `/personal-os-decide [title]` | A decision record with one approver and the reason |
| `/personal-os-brief [topic]` | A written brief, checked before you send it |
| `/personal-os-cascade` | Weekly updates for your team, your peers and your boss |
| `/personal-os-remember` | Files something you just said where it belongs |
| `/personal-os-forget [name] [what]` | Removes it, and keeps it from coming back |
| `/personal-os-career-evidence` | Your wins with their sources, ready for a review |

There are more for interviews, writing in your voice and processing your inbox.

## Install

You need a Mac, [Claude Code](https://claude.com/claude-code) and Python 3.

```bash
git clone https://github.com/jackolicious/personal-os.git
bash personal-os/setup.sh
```

Setup asks where your vault should go, copies the installer there, and prints one command to run next. That command starts Claude, which interviews you and builds the vault.

Or open this repo in Claude Code and say "install this". It puts your vault in a folder of its own, never in the clone.

**Then try it.** Drop one meeting transcript into `Inbox/`, open Claude in your vault, and run `/personal-os-process-inbox`.

### Add when you want it

- **Overnight runs.** A background job processes new notes at 2am, has a briefing ready at 5am, and looks at the week ahead on Sunday evening. Say yes in the interview, or run `bash _system/scripts/automation.sh on` later. Your Mac has to be on and plugged in. If the job stops, your next Claude session tells you.
- **Meeting tools.** Granola, Fireflies, Zoom, Otter and Fathom all work once their transcripts reach `Inbox/`. `Inbox/CLAUDE.md` in your vault has the steps for each.
- **PDFs.** `pip install markitdown`.
- **Calendar and Gmail.** Connect them in Claude Code for meeting prep and tap-to-close links in your briefing. Everything else works without them.
- **Obsidian.** A good way to browse the files and sync them to your phone. Any markdown editor will do.

## Privacy and cost

- **Where it lives:** in one folder on your Mac. There is no account and no server behind this project.
- **What leaves your Mac:** the text Claude reads while it works goes to Anthropic, as in any Claude Code session. If you connect Gmail, a calendar or a meeting tool, those services are involved too.
- **Claude conversations:** the interview asks what the nightly job may read: conversations from this vault only, everything on your Mac, or none. Change it in `_system/data/memory-config.json`.
- **Cost:** the project is free. Claude's work counts toward your Claude plan, and overnight runs use more of it, mostly in line with how much you drop in.
- **Other people's words:** transcripts hold things people told you. Check your company's rules before you record or store them.

**What is portable:** the memory. It is markdown, with a few JSON files for commitments and logs. Your vault includes an `AGENTS.md`, so other AI tools can find their way around. The commands and the overnight job are built for Claude Code on a Mac.

**To uninstall:** run `bash _system/scripts/automation.sh off`, then delete `~/.cache/personal-os` and your vault folder. Keep the vault if you want the notes.

## What is in the vault

```
vault/
├── CLAUDE.md, AGENTS.md   ← the guide every assistant reads first
├── GOALS.md, PILLARS.md, HEARTBEAT.md   ← what matters this quarter, always, and this week
├── Inbox/                 ← drop anything here
├── Meetings/              ← summaries and action items
├── 1on1s/, People/        ← a folder per person, your team and stakeholders
├── Projects/              ← a state page per project
├── Decisions/             ← decision records
├── Knowledge/
│   ├── annotated/         ← your sources, summarized and cited
│   └── wiki/              ← what is true now, by topic
├── Interviews/            ← roles you are interviewing for
├── profile/               ← how you write, decide and like to be coached
└── _system/               ← workflows, data, briefings and logs
```

It stays quick because most work reads summaries and wiki pages, not raw transcripts. A summary runs a few hundred tokens, where a transcript runs 5,000 to 15,000. Each new file is processed once.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). The most useful contributions are fixes to workflows you have run on real work.

MIT licensed. See [LICENSE](LICENSE).
