# Server-only hidden content

Hidden skill mapping, badge condition tables, and couple synergy thresholds from the content pack §6–§7 live on the backend in production.

They must **not** ship in the mobile client bundle or public API responses. The app only receives earned-badge events and silhouetted UI placeholders.

See `hidden_badge_seed.json` for the internal condition list used when the Cloud Run API is wired up.