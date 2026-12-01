BEGIN;

INSERT INTO dalil.users (id) VALUES
    ('00000000-0000-4000-8000-000000000001'),
    ('00000000-0000-4000-8000-000000000002');

WITH documents AS (
    INSERT INTO dalil.documents (user_id, source_name, content_sha256)
    VALUES
        ('00000000-0000-4000-8000-000000000001', 'algebra.txt', repeat('1', 64)),
        ('00000000-0000-4000-8000-000000000002', 'physics.txt', repeat('2', 64))
    RETURNING id, source_name
)
INSERT INTO dalil.chunks (document_id, position, content)
SELECT id, 0, 'Synthetic study excerpt from ' || source_name FROM documents;

WITH conversations AS (
    INSERT INTO dalil.conversations (user_id, title)
    VALUES
        ('00000000-0000-4000-8000-000000000001', 'Algebra review'),
        ('00000000-0000-4000-8000-000000000002', 'Physics review')
    RETURNING id
)
INSERT INTO dalil.messages (conversation_id, role, content)
SELECT id, 'user', 'Summarize the first section.' FROM conversations;

INSERT INTO dalil.evaluation_runs (dataset, model)
VALUES ('synthetic-smoke-fixture', 'fixture-model');

INSERT INTO dalil.audit_events (actor_id, action)
VALUES ('00000000-0000-4000-8000-000000000001', 'fixture_created');

COMMIT;
