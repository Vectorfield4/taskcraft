-- A runner may be pinned to one agent. Existing runners remain general-purpose (NULL).
ALTER TABLE agent_runners
    ADD COLUMN agent_id uuid REFERENCES agents(id) ON DELETE CASCADE;

CREATE INDEX agent_runners_agent
    ON agent_runners (workspace_id, agent_id)
    WHERE agent_id IS NOT NULL;

CREATE INDEX agent_runs_queued_by_agent
    ON agent_runs (workspace_id, agent_id, created_at)
    WHERE state = 'queued';
