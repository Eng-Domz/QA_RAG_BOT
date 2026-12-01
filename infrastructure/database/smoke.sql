BEGIN;

DO $$
DECLARE
    algebra_id bigint;
BEGIN
    SELECT id INTO STRICT algebra_id
    FROM dalil.documents WHERE source_name = 'algebra.txt';

    IF (SELECT count(*) FROM dalil.chunks) <> 2 THEN
        RAISE EXCEPTION 'Expected two documents with a chunk at position zero';
    END IF;

    BEGIN
        INSERT INTO dalil.chunks (document_id, position, content)
        VALUES (algebra_id, 0, 'Duplicate position');
        RAISE EXCEPTION 'Expected a duplicate position to be rejected';
    EXCEPTION WHEN unique_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO dalil.chunks (document_id, position, content)
        VALUES (-1, 0, 'Missing parent');
        RAISE EXCEPTION 'Expected a chunk without a document to be rejected';
    EXCEPTION WHEN foreign_key_violation THEN
        NULL;
    END;

    DELETE FROM dalil.documents WHERE id = algebra_id;
    IF EXISTS (SELECT FROM dalil.chunks WHERE document_id = algebra_id)
        OR NOT EXISTS (
            SELECT FROM dalil.chunks AS chunk
            JOIN dalil.documents AS document ON document.id = chunk.document_id
            WHERE document.source_name = 'physics.txt'
        )
    THEN
        RAISE EXCEPTION 'Deleting a document must remove only its own chunks';
    END IF;
END $$;

-- Grant SELECT inside this transaction so the check exercises RLS itself.
CREATE ROLE dalil_smoke_reader NOLOGIN;
GRANT USAGE ON SCHEMA dalil TO dalil_smoke_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA dalil TO dalil_smoke_reader;
SET LOCAL ROLE dalil_smoke_reader;

DO $$
DECLARE
    table_name text;
    has_visible_rows boolean;
BEGIN
    FOREACH table_name IN ARRAY ARRAY[
        'users', 'documents', 'chunks', 'conversations', 'messages',
        'evaluation_runs', 'audit_events'
    ]
    LOOP
        EXECUTE format('SELECT EXISTS (SELECT FROM dalil.%I)', table_name)
            INTO has_visible_rows;
        IF has_visible_rows THEN
            RAISE EXCEPTION 'Expected RLS to hide all rows in dalil.%', table_name;
        END IF;
    END LOOP;
END $$;

ROLLBACK;
