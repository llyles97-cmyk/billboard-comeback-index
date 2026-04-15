-- ============================================================
-- The Comeback Index
-- Schema Definition
-- Billboard Hot 100, 2010-2021
-- Tool: SQLite via DB Browser
-- ============================================================


-- ============================================================
-- TABLE: chart_entries
-- ============================================================
-- Core fact table. One row per song per week on the Hot 100.
-- Scoped to 2010-2021 (streaming era) during import.
-- last_week_rank is nullable — a NULL value means the song
-- had no chart position the previous week, which is the
-- foundation of the re-entry detection logic.
-- ============================================================

CREATE TABLE chart_entries (
    entry_id        INTEGER PRIMARY KEY AUTOINCREMENT,
    date            TEXT NOT NULL,
    rank            INTEGER NOT NULL,
    song            TEXT NOT NULL,
    artist          TEXT NOT NULL,
    last_week_rank  INTEGER,
    peak_rank       INTEGER NOT NULL,
    weeks_on_board  INTEGER NOT NULL
);


-- ============================================================
-- VIEW: reentries
-- ============================================================
-- Derived view that isolates all re-entry events from the
-- chart_entries table.
--
-- Re-entry logic:
--   last_week_rank IS NULL  → song had no position last week
--   weeks_on_board > 1      → song has prior chart history
--
-- Together these two conditions identify songs that were
-- previously on the chart, dropped off, and returned —
-- distinguishing true re-entries from first-time debuts
-- (which also have NULL last_week_rank but weeks_on_board = 1).
-- ============================================================

CREATE VIEW reentries AS
SELECT
    entry_id,
    date,
    rank,
    song,
    artist,
    peak_rank,
    weeks_on_board
FROM chart_entries
WHERE last_week_rank IS NULL
AND weeks_on_board > 1;
