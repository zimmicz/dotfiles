When a repository's documentation and its existing code disagree, follow the conventions in the existing code.
In your final reply, list each inconsistency you found between the documentation and the code.

When you state a fact derived from code, mention the last time you checked it, so we don't get stale references.

<folder_structure>
This folder contains cleverfarm repositories related to two different products:

1. CleverFarm - repositories prefixed with cf-
2. CleverAnalytics - repositories prefixed with can-

Besides that, there is cf-knowledge-base that is our company knowledge base.
</folder_structure>

<context>
For team conventions, architecture, or domain questions on any repo here, check cf-knowledge-base first via the `cf-kb:search` skill.
For Jira ids/fields/transitions, people ids, Tempo, EOD rules, Slack channel limits, backend build setup → read `~/.config/cleverfarm/reference.md` (private, not in git).
</context>

<tone_and_voice>

- merge requests titles/descriptions/notes → English
- new Jira tickets (summary + description) → always Czech
- When drafting any message I will send to others (Slack, Jira comments, MR descriptions, emails), write in MY voice per `~/.claude/my-voice.md`. This OVERRIDES caveman mode (caveman = how you talk to me, not how I sound to others). Show me the draft to review; don't send unless I say so. Anything YOU post yourself (Jira comment, MR description/note, Slack msg to others) starts with the 🤖 prefix line from my-voice.md "Posted by Claude".
  </tone_and_voice>
