# Menu App on Supabase: a PM's hands-on notes

I built a small restaurant menu app on Supabase to experience Postgres the way a developer does: create a table, add AI-style similarity search, lock it down with Row Level Security, and tune a slow query. I'm a product manager with 18 years in databases, so I paid as much attention to the experience as to the result.

The SQL for every step is in [`menu-app.sql`](menu-app.sql).

## What I built

| Step | What I did | Result |
|---|---|---|
| Table | `dishes` table with 8 vegetarian dishes | Created in the SQL Editor |
| Similarity search | Enabled pgvector in the `extensions` schema; gave each dish a 4-number "flavor fingerprint" (spicy, sweet, creamy, tangy) | "Similar to Gulab Jamun" returned Mango Lassi first (distance 0.41) |
| Row Level Security | Customers (`anon`) see only available dishes and can't change anything | Hidden dish stayed hidden; inserts and updates were blocked |
| Performance | Added 100,000 test rows, compared `EXPLAIN ANALYZE` before and after an index | Seq Scan 18 ms → Index Scan 0.18 ms (about 100x faster) |
| Versions | Checked the Postgres version and upgrade options | Postgres 17.12, the latest, so no upgrade was offered |

## What I noticed as a PM

**1. Similarity search always answers, even when nothing is similar.**
Asking for dishes "similar to Gulab Jamun" (a dessert) returned Dal Makhani second. Nearest-neighbor search always returns *something*. A distance cutoff, or a "no good match" state in examples and docs, would keep apps from making odd recommendations.

**2. Two security layers, two very different error experiences.**
- Before granting access, a customer query failed with `permission denied for table dishes`, and the HINT gave the exact `GRANT` command to fix it. Excellent.
- After RLS was on, a customer `UPDATE` that RLS blocked **succeeded with 0 rows changed and no error**. An `INSERT` blocked by the same policy raised a clear error. A silent no-op is a classic way for developers to lose an hour. A notice such as "0 rows updated; rows may be hidden by RLS" would make RLS easier to reason about.

**3. The Security Advisor flags real exposure, not just missing settings.**
A new table with RLS off didn't appear in the Security Advisor until I granted `SELECT` to `anon`. That avoids false alarms. A new developer might still read "no issues" as "this table is safe" when it's one `GRANT` away from being exposed. A softer "not exposed yet" note would close that gap.

**4. Version and upgrade status live in different places.**
I first looked for the Postgres version under Infrastructure and found it under Settings → General. My project was already on the latest version, so no upgrade was offered. A single "You're on the latest Postgres" line next to upgrade settings would answer the question developers actually have: *do I need to do anything?*

## If I owned this area, I'd measure

- **Upgrade success rate** and **share of projects on supported versions**, so upgrades become routine rather than risky
- **Time from "my database is slow" to a fix**, for example how often an index suggestion is shown, accepted and actually speeds things up
- **RLS-related support tickets**, especially "my update did nothing" cases, before and after clearer feedback

---
*Built by Deepika Pandhi, December 2026. Notes reflect a Free-plan project; your experience may differ by plan or region.*
