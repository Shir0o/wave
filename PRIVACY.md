# Wave Privacy Policy and Notice at Collection

Effective date: January 2, 2027

Wave is a hydration tracking app developed for iOS and Android. This policy
explains what data Wave handles, why, how it is stored, and the choices you
have.

## Notice at Collection

When you use Wave we collect the information you enter into the app:

- **Hydration and health logs**: drink name, type, volume, hydration value,
  caffeine estimate, timestamp, batch grouping, and source (for example
  Quick add, Milestone, Exact amount, or Health Connect).
- **App settings**: daily hydration goal, unit preference, theme, reminder
  schedule and active hours, and Health Connect permission toggles.
- **Optional Health Connect / Apple Health data**: only when you explicitly
  turn on Health Connect or Apple Health sync. Depending on the permissions
  you grant, Wave reads steps, body weight, and water logs, and writes water
  and caffeine entries.
- **Optional AI connector**: only when you turn it on in Settings, Wave sends
  daily water totals derived from your logs to an MCP connector you run in your
  own Cloudflare account. The snapshot contains each logged day's date, total
  hydration in ounces, number of drinks, first and last drink times, and your
  current daily goal. It never includes drink names, caffeine, steps, body
  weight, or entries whose source is Health Connect. You choose the connector
  address and sync token; AI apps you authorize can read the snapshot.
- **No account or contact data**: Wave does not require an account and does
  not collect your name, email address, contacts, location, or advertising
  identifiers.

Wave does not operate a backend server for your logs (the optional AI connector
runs in your own Cloudflare account, not ours), does not include third-party
analytics or advertising SDKs, and does not sell or share your personal
information.

## How We Use Data

Wave uses the data above only to:

- show your hydration progress, history, trends, and streaks;
- store your reminder schedule;
- optionally sync hydration and related health data with Health Connect or
  Apple Health when you grant permission;
- send daily water totals to the optional AI connector you turn on and run
  yourself; and
- personalize your daily goal if you enable activity or weight permissions.

## Storage, Security, and Retention

Hydration logs are stored on your device and encrypted at rest. The
encryption key is held in the platform secure keystore (iOS Keychain or
Android Keystore-backed storage). Android Auto Backup is disabled. Data
exports are plaintext JSON and are not encrypted. When you copy an export to
the clipboard, Wave clears the clipboard after 60 seconds while the app is
open, or when you next return to Wave if the 60 seconds have elapsed. If the
operating system closes Wave or blocks background clipboard access, the
clipboard may not be cleared automatically; clear it manually if needed.

We retain your data on your device until you delete it or uninstall the app.
You can export your data or delete all locally stored data at any time from
the **Settings → Data & Privacy** section. Deleting all data removes your logs,
settings, and the local encryption key from Wave, and also erases the published
copy and the saved connector address and token; if the connector cannot be
reached, Wave says so and still deletes what is on the phone. It does not remove
records Wave already wrote to Health Connect or Apple Health; those records
remain in those platforms and are governed by the permissions you grant there.
You can delete or revoke access at any time in the platform settings.

## Optional AI Connector

The AI connector is off by default. When you turn it on, Wave publishes daily
totals to an MCP server that you run in your own Cloudflare account. Each day
contains only the date, total hydration in ounces, number of drinks, and the
first and last drink times, along with your current daily goal. Drink names,
caffeine, steps, body weight, and Health Connect entries are never sent. The
snapshot is stored encrypted with a key derived from your sync token, and AI
apps you authorize can read it. To erase it, turn the connector off with
**Turn off and erase** in Settings or use **Delete all data**; both also remove
the saved address and token from your phone, and **Delete all data** still
deletes local data if the connector cannot be reached.

## Your Privacy Rights

If you are a California resident, the California Consumer Privacy Act
(CCPA/CPRA) and the California Online Privacy Protection Act (CalOPPA) give
you the right to know what personal information is collected, to request
access to it, to request deletion, to correct inaccurate information, and to
opt out of sale or sharing. You also have the right to limit the use and
disclosure of sensitive personal information: hydration, weight, and steps
data are used only to provide the app features on your device and are never
sold, shared, or used for advertising or profiling. Wave has no ads,
analytics, or third-party tracking scripts and performs no cross-site
tracking regardless of Do Not Track or Global Privacy Control (`Sec-GPC: 1`)
signals. Wave does not sell or share personal information and does not
discriminate against users who exercise these rights.

You can exercise access, correction, and deletion rights directly in the app:
use **Export data** and **Delete all data** in **Settings → Data & Privacy**,
and tap any logged drink on the Home screen to correct its name, volume, or
hydration value. For any other request, contact the operator using the
details in [Contact](#contact) below.

## Contact

Wave is developed and operated by Tony Wang (Shir0o). For privacy requests
or questions, email yilongwang05@gmail.com. You can also submit a private
report through the repository's security advisories at
https://github.com/Shir0o/wave/security/advisories/new; please do not open a
public issue for privacy requests.

## Children's Privacy

Wave is not directed to children under 13, and we do not knowingly collect
personal information from children under 13.

## Third-Party Integrations

Wave does not send data to third-party integrations except the optional AI
connector you turn on. When enabled, daily water totals go to the Cloudflare
Worker you run and to the AI apps you authorize, which may send them to their
own model providers; Wave cannot control what those apps do with them. Health
Connect and Apple Health are used only when you explicitly opt in and grant
permissions.

## Changes

We may update this policy as the app changes. Material changes will be
reflected in the in-app Privacy Policy screen and this document.
