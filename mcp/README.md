# Wave AI connector

A small MCP server that runs in your own Cloudflare account. It lets Claude or
another AI app read the daily water totals Wave publishes from your phone.

**It can see** each logged day's date, total hydration in ounces, drink count,
and first and last drink times, plus the current daily goal.
**It cannot see** drink names, caffeine, steps, body weight, or Health Connect
entries. Days with no log are listed as missing, not as zero.

```
Wave app ── publishes daily totals ──▶ Worker ◀── reads ── AI app
```

## Set it up

You need Node 22.19 or newer and a Cloudflare account. The free plan is enough.

1. Deploy, then set two secrets. Make both up with a password manager and keep
   them there.

   ```sh
   cd mcp
   npm ci
   npx wrangler deploy
   npx wrangler secret put MCP_ACCESS_PASSWORD   # 12+ characters
   npx wrangler secret put WAVE_SYNC_TOKEN       # 32+ characters
   ```

   The first deploy creates the storage it needs, may add its ID to
   `wrangler.toml` (you don't have to commit that), and prints the address.
2. In Wave, open **Settings → AI connector**, enter the address and the sync
   token, and tap **Turn on and publish**.
3. In the AI app, add a custom connector with the address plus `/mcp`, and enter
   the access password when it asks.

## Tools

| Tool | What it does |
| --- | --- |
| `water_overview` | When Wave last published, the first and last logged day, how many days have entries, and the current goal. |
| `daily_water` | One row per logged day between two dates (at most 400 days), plus `days_without_entries`. |

A snapshot holds up to 4,000 days.

## Security

- The snapshot is encrypted with a key derived from `WAVE_SYNC_TOKEN`. Anyone
  who controls your Cloudflare account can still read it, because the Worker
  needs that token to answer.
- Changing `WAVE_SYNC_TOKEN` makes what is stored unreadable. Turn the connector
  off and on again in Wave with the new token.
- Changing `MCP_ACCESS_PASSWORD` stops new connections, not existing ones.
  **Turn off and erase** in Wave removes the data and disconnects every AI app.
- Password attempts are limited to about 10 a minute per address. Request logs
  are off.

## Develop

`npm test` runs the real Worker locally, including sign-in and storage. For
`npx wrangler dev`, put both secrets in `mcp/.dev.vars`, which Git ignores.
