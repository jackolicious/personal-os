# Phase 0: Installer Interview
_Depends on: nothing — run FIRST, before Phase 1_

This phase personalizes the vault before any files are created. Ask these questions
ONE AT A TIME. Wait for each answer before proceeding.

---

## Questions

**Q0:** What's your email address?

_(Used for the acknowledgment loop: open loops in your daily briefing include a tap-to-close link that fires a self-email. Example: "you@example.com")_

---

**Q1:** What's your name, role, and company — and what's your start date there?

_(Example: "Alex Chen, Head of Product at Acme, started March 2026")_

---

**Q2:** Who are your direct reports? Give me each person's name and title.

_(Example: "Sarah Kim — Senior PM, Jordan Lee — PM, Priya Patel — Design Lead")_

---

**Q3:** How do you communicate? Describe your writing style in 2–3 sentences.

Think about: formal or casual tone, bullets or prose, concise or detailed, any phrases you use a lot, what "good" writing looks like to you.

_(Example: "I'm direct and concise — I lead with the conclusion and keep bullets tight. I avoid corporate jargon. My cascade updates are usually 3–5 bullets per audience, no fluff.")_

---

**Q4:** How should your AI chief of staff coach you?

Think about: how blunt you want it to be, whether you want it to challenge your thinking, how it should flag risks or blind spots.

_(Example: "Direct and blunt — tell me what I'm missing. Don't soften feedback. Push back if I seem to be avoiding something.")_

---

**Q5:** What are the 2–3 topics most relevant to your work right now?

_(Example: "AI product strategy, team onboarding, competitive landscape for enterprise SaaS")_

---

**Q6:** What do you most want surfaced from 1on1 synthesis?

Think about: team morale signals, blockers, growth conversations, political dynamics, alignment gaps, etc.

_(Example: "Blockers and morale first, then growth signals. Flag if someone mentions the same concern two sessions in a row.")_

---

**Q7:** What are your 4–6 ongoing strategic responsibilities in this role?

These are your *pillars* — not quarterly goals, but the dimensions of the job that stay consistent
for 6–12 months. Everything you work on ladders up to one of these.

_(Example CPO pillars: "Product Strategy, Engineering Partnership, Customer & Market Intelligence,
Team & Culture, Executive Alignment, Platform & Technical Foundation")_

---

**Q8:** The nightly job can read your Claude conversations and save decisions, opinions and corrections to your wiki. Which may it read?

- **This vault only** (default): conversations you start in this folder
- **Everything on this Mac**: also your other Claude Code projects and Cowork sessions
- **None**

_(The raw text stays on your Mac, outside the vault, and goes to Claude the same way the conversations did. What it saves lands in `Knowledge/wiki/`. You can change this later in `_system/data/memory-config.json`.)_

---

**Q9:** Should your Mac process new notes overnight and have a briefing ready each morning?

- **Yes**: a background job runs at 2am, 5am and Sunday evening, using your Claude plan. Your Mac has to be on and plugged in
- **No**: run `/personal-os-process-inbox`, `/personal-os-nightly` and `/personal-os-daily-briefing` when you want them

_(You can change this any time with `bash _system/scripts/automation.sh on` or `off`.)_

---

## After all answers: write `_bootstrap/interview-answers.md`

```markdown
# Interview Answers
_Captured during bootstrap setup_

## Identity
- Name: [Q1 answer — name]
- Role: [Q1 answer — role]
- Company: [Q1 answer — company]
- Start date: [Q1 answer — date]
- Email: [Q0 answer — email address]

## Direct Reports
[Q2 answer — one line per person]

## Writing Style
[Q3 answer verbatim]

## Coaching Tone
[Q4 answer verbatim]

## Knowledge Focus
[Q5 answer — 2–3 topics as bullet list]

## 1on1 Focus
[Q6 answer verbatim]

## Strategic Pillars
[Q7 answer — one pillar per line]

## Conversation memory
[Q8 answer: vault, all or off]

## Background job
[Q9 answer: yes or no]
```

**Confirm with one line** ("Interview complete — answers saved to _bootstrap/interview-answers.md"), then proceed to Phase 1.
