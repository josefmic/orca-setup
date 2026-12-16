# Network gates

In the live setup, most work services (the code host, monitoring, clusters) are reachable only on a VPN. Slack, Gmail, Google Calendar and the hosted Jira need none.

How the live setup gates on it:
- `vpn-gate <net>` exits 0 when the VPN is up. It checks with `dig`: an internal host resolves to a private address, or an internal DNS server answers.
- A scheduled automation that needs a VPN has `--precheck "vpn-gate <net>"`, so it skips while the VPN is down.
- A daily or weekly job adds `--catch-up <its automation id>`: when the VPN is down, `vpn-gate` writes a marker file. A launchd job (`vpn-watch`, every 60 s) runs the automation once the VPN is back and removes the marker.
- A bot the router starts has `"vpn": [...]` in its `route.json`; the router uses the same catch-up.
- If a VPN a bot needs is down in a conversation, it says so in one line and stops. It never reports this as an incident or a failure.

What this repo ships instead:
- `bin/net-gate <host|url>...` exits 0 when every target answers over HTTPS. It is new for sharing, because `vpn-gate` holds private hosts and addresses.
- Use it as an automation `--precheck`, as a route `precheck`, or as a router source `precheck`.
- It has no catch-up. A run it skips is not retried; the router's event stays in the bot's inbox until the bot's next run.
