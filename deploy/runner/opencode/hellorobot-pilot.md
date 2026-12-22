# Hellorobot news collection pilot

This preset is for recurring discovery and triage tasks. It does not publish to
WordPress. A separate TaskCraft task must explicitly request translation or
publication before the article pipeline proceeds past discovery.

## TaskCraft agent

- Name: `Hellorobot News Collector`
- Handle: `hellorobot-news`
- Repository: the Git integration for the Hellorobot repository
- Project access: add the agent account as a member of `HELL`
- Runner: pin the dedicated OpenCode runner to this agent
- Instructions:

  > Read the repository's `AGENTS.md` and use the mounted `news-fetcher` and
  > `candidates-triage` skills. For each assigned task, recompute the rolling
  > news window in Europe/Moscow from one calendar month before today through
  > today, inclusive. Fetch candidates from `scripts/sources.json`, deduplicate
  > by story against `articles/`, apply the project's quality and topic-mix
  > gates, and save dated candidate, shortlist and interest files under
  > `docs/research/`. Check the available collected-post records too; if there
  > is no current WordPress dump, state that coverage is limited to the local
  > archive. Report counts, shortfall and rejection reasons. The
  > weekday/weekend counts are targets, never quotas. Do not translate articles
  > or publish to WordPress unless the issue explicitly asks for it.

## Recurring issue template

- Project: `HELL`
- Name: `Сбор новостей робототехники`
- Type: `Task`
- Title: `Кандидаты новостей робототехники — {date}`
- Labels: `news`, `editorial`
- Assignee: `Hellorobot News Collector`
- Schedule: daily, including weekends, at 08:00 in `Europe/Moscow`
- Schedule JSON: `{"every":"day","at":"08:00","tz":"Europe/Moscow"}`
- Description:

  > Собери и отфильтруй кандидатов новостей робототехники за скользящий месяц
  > по правилам `AGENTS.md`. Сохрани результаты в `docs/research/`. Сверь истории
  > с локальным архивом статей, укажи короткую сводку и причины отклонения.
  > Ничего не переводи и не публикуй в WordPress.

Assign the agent in this template to affect only this recurring series. Set the
project's **Default assignee** to the agent only if every newly created HELL issue
should also start it. Existing issues stay unchanged and can be assigned one by
one after the agent is active.

## Create it

1. In workspace **Administration → Agents**, create the agent, give its account a
   member role in HELL, and attach the HELL repository integration.
2. Test the agent on one issue, review its output, then set **Who can start it** to
   **Everyone** so scheduled issues can trigger it.
3. Add a runner scoped to `Hellorobot News Collector` and register the container
   using `README.md` in this directory.
4. In **HELL → Project settings → Templates**, create the recurring template above
   and select the agent as its assignee.
5. Confirm the first generated issue is assigned to the agent and appears in its
   run queue before relying on the schedule.
