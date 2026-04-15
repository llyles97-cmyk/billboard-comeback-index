-- ============================================================
-- The Comeback Index
-- Analysis Queries
-- Billboard Hot 100, 2010-2021
-- Tool: SQLite via DB Browser
-- ============================================================


-- ============================================================
-- QUERY 1: Re-entry Volume by Year
-- ============================================================
-- Purpose: Measure whether chart comebacks are increasing over
-- time in the streaming era. A rising trend would suggest that
-- platform mechanics (TikTok, algorithmic surfacing, playlist
-- curation) are structurally changing how catalog music behaves
-- on the chart.
-- Finding: Re-entries grew 89% from 2014 (89) to 2020 (168).
-- The sharpest single-year acceleration occurred 2019 to 2020.
-- ============================================================

SELECT
    SUBSTR(date, 1, 4) AS year,
    COUNT(*) AS reentry_count
FROM reentries
GROUP BY year
ORDER BY year ASC;


-- ============================================================
-- QUERY 2: Artist Re-entry Leaderboard
-- ============================================================
-- Purpose: Identify which artists generate the most chart
-- comebacks and whether volume is driven by catalog breadth
-- (many songs returning) or catalog depth (few songs returning
-- repeatedly). These are fundamentally different mechanics with
-- different strategic implications for labels and A&R teams.
-- Finding: Taylor Swift leads on breadth (23 re-entries, 17
-- songs). Travis Scott leads on depth (11 re-entries, 5 songs).
-- Mariah Carey is an outlier — 9 re-entries, 1 song.
-- ============================================================

SELECT
    artist,
    COUNT(*) AS reentry_count,
    COUNT(DISTINCT song) AS unique_songs
FROM reentries
GROUP BY artist
ORDER BY reentry_count DESC
LIMIT 15;


-- ============================================================
-- QUERY 3: Rank Improvement on Comeback
-- ============================================================
-- Purpose: Determine whether songs return to the chart at
-- stronger or weaker positions than they originally debuted.
-- A negative rank_difference (lower number = higher chart
-- position) indicates a song came back stronger than it started.
-- This tests whether re-entries represent genuine audience
-- growth or just residual recognition.
-- Finding: Cruise by FGL improved 91 ranks on re-entry —
-- the largest improvement in the dataset. Debut rank is a
-- moment-in-time signal, not a ceiling.
-- ============================================================

SELECT
    r.song,
    r.artist,
    MIN(r.rank) AS best_reentry_rank,
    MIN(ce.peak_rank) AS original_peak,
    MIN(r.rank) - MIN(ce.peak_rank) AS rank_difference
FROM reentries r
JOIN chart_entries ce
    ON r.song = ce.song
    AND r.artist = ce.artist
WHERE ce.weeks_on_board = 1
GROUP BY r.song, r.artist
ORDER BY rank_difference ASC
LIMIT 20;


-- ============================================================
-- QUERY 4: Chart Longevity — Re-entry vs. First Entry
-- ============================================================
-- Purpose: Compare how long comeback songs stay on the chart
-- versus songs making their first sustained appearance. If
-- re-entries generate shorter runs, that supports the thesis
-- that comeback attention is event-driven (a spike) rather
-- than indicative of rebuilt audience loyalty (a sustained run).
-- UNION ALL combines both groups into a single comparison table.
-- Finding: Re-entry songs average 6.28 weeks per appearance.
-- First-entry songs that stick average 10.99 weeks — a 4.71
-- week gap that quantifies the difference between attention
-- and retention.
-- ============================================================

SELECT
    'Re-entry' AS entry_type,
    ROUND(AVG(weeks_on_board), 2) AS avg_weeks,
    MAX(weeks_on_board) AS max_weeks,
    COUNT(DISTINCT song) AS song_count
FROM reentries

UNION ALL

SELECT
    'First Entry' AS entry_type,
    ROUND(AVG(weeks_on_board), 2) AS avg_weeks,
    MAX(weeks_on_board) AS max_weeks,
    COUNT(DISTINCT song) AS song_count
FROM (
    SELECT song, artist, MAX(weeks_on_board) AS weeks_on_board
    FROM chart_entries
    GROUP BY song, artist
) AS song_totals
WHERE weeks_on_board >= 1;


-- ============================================================
-- QUERY 5: Longest Gap Between Original Run and Comeback
-- ============================================================
-- Purpose: Find songs with the largest time gap between their
-- first chart appearance and their re-entry. Long gaps reveal
-- the mechanism behind the comeback — a song returning after
-- 5+ years is almost certainly driven by an external event
-- (seasonal, biographical, or algorithmic) rather than
-- organic listener rediscovery.
-- JULIANDAY converts date strings to a numeric value so gap
-- can be calculated in days, then divided by 365.25 for years.
-- Finding: Two distinct comeback types emerge — seasonal
-- institutions (Michael Buble, Kelly Clarkson) that return
-- every December by calendar, and cultural surges (Avicii,
-- Juice WRLD) that return after biographical moments.
-- ============================================================

SELECT
    r.song,
    r.artist,
    MIN(ce.date) AS original_chart_date,
    MIN(r.date) AS reentry_date,
    CAST(
        (JULIANDAY(MIN(r.date)) - JULIANDAY(MIN(ce.date))) / 365.25
    AS INTEGER) AS years_gap,
    r.peak_rank AS reentry_peak
FROM reentries r
JOIN chart_entries ce
    ON r.song = ce.song
    AND r.artist = ce.artist
WHERE ce.last_week_rank IS NULL
AND ce.weeks_on_board = 1
GROUP BY r.song, r.artist
HAVING years_gap > 0
ORDER BY years_gap DESC
LIMIT 20;
