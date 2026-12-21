<div align="center">

<img src="https://raw.githubusercontent.com/zhfahim/anchor/main/web/public/icons/anchor_icon.png" alt="Anchor" width="120" height="120">

# Anchor

**An offline-first, self-hostable note-taking application**

[Features](#features) · [Install](#self-hosting-with-docker) · [Mobile App](#mobile-app) · [Contributing](#contributing)

[![Version](https://img.shields.io/github/v/release/zhfahim/anchor?label=version&style=for-the-badge)](https://github.com/zhfahim/anchor/releases)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL%20v3-blue.svg?style=for-the-badge)](LICENSE)
[![Docker](https://img.shields.io/badge/Docker-Ready-2496ED.svg?style=for-the-badge&logo=docker)](https://github.com/zhfahim/anchor/pkgs/container/anchor)
[![Discord](https://img.shields.io/discord/1487830114795257906?label=Discord&style=for-the-badge)](https://discord.gg/sAfqjy8EYK)

<a href="https://trendshift.io/repositories/18646" target="_blank"><img src="https://trendshift.io/api/badge/repositories/18646" alt="ZhFahim%2Fanchor | Trendshift" style="width: 250px; height: 55px;" width="250" height="55"/></a>

Anchor focuses on speed, privacy, simplicity, and reliability across mobile and web. Notes are stored locally, editable offline, and synced across devices when online.

<a href="https://play.google.com/store/apps/details?id=com.zhfahim.anchor"><img src="https://img.shields.io/badge/Get_it_on_Google_Play-000000?style=for-the-badge&logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNTYgMjgzIj48cGF0aCBmaWxsPSIjZWE0MzM1IiBkPSJNMTE5LjU1MyAxMzQuOTE2TDEuMDYgMjU5LjA2MWEzMi4xNCAzMi4xNCAwIDAgMCA0Ny4wNjIgMTkuMDcxbDEzMy4zMjctNzUuOTM0eiIvPjxwYXRoIGZpbGw9IiNmYmJjMDQiIGQ9Ik0yMzkuMzcgMTEzLjgxNEwxODEuNzE1IDgwLjc5bC02NC44OTggNTYuOTVsNjUuMTYyIDY0LjI4bDU3LjIxNi0zMi42N2EzMS4zNDUgMzEuMzQ1IDAgMCAwIDAtNTUuNTM3eiIvPjxwYXRoIGZpbGw9IiM0Mjg1ZjQiIGQ9Ik0xLjA2IDIzLjQ4N0EzMC42IDMwLjYgMCAwIDAgMCAzMS42MXYyMTkuMzI3YTMyLjMgMzIuMyAwIDAgMCAxLjA2IDguMTI0bDEyMi41NTUtMTIwLjk2NnoiLz48cGF0aCBmaWxsPSIjMzRhODUzIiBkPSJtMTIwLjQzNiAxNDEuMjc0bDYxLjI3OC02MC40ODNMNDguNTY0IDQuNTAzQTMyLjg1IDMyLjg1IDAgMCAwIDMyLjA1MSAwQzE3LjY0NC0uMDI4IDQuOTc4IDkuNTM0IDEuMDYgMjMuMzk5eiIvPjwvc3ZnPg%3D%3D" alt="Get it on Google Play"></a>
<a href="https://apps.obtainium.imranr.dev/redirect?r=obtainium://app/%7B%22id%22:%22com%2Ezhfahim%2Eanchor%22,%22url%22:%22https://github%2Ecom/ZhFahim/anchor%22,%22author%22:%22ZhFahim%22,%22name%22:%22Anchor%20Notes%22,%22additionalSettings%22:%22%7B%5C%22about%5C%22:%5C%22Offline%20first,%20self%20hostable%20note%20taking%20application%2E%5C%22%7D%22%7D"><img src="https://img.shields.io/badge/Get_it_on_Obtainium-483479?style=for-the-badge&logo=obtainium&logoColor=white" alt="Get it on Obtainium"></a>
<a href="https://apps.apple.com/app/id6829012070"><img src="https://img.shields.io/badge/GET_IT_ON-APP_STORE-0D96F6?style=for-the-badge&logo=apple&logoColor=white" alt="Get it on App Store"></a>

</div>

## Screenshots

<div align="center">
  <img src="https://raw.githubusercontent.com/zhfahim/anchor/main/.github/assets/screenshot-web-light.png" alt="Web Light Mode" width="45%">
  <img src="https://raw.githubusercontent.com/zhfahim/anchor/main/.github/assets/screenshot-web-dark.png" alt="Web Dark Mode" width="45%">
</div>

<div align="center">
  <img src="https://raw.githubusercontent.com/zhfahim/anchor/main/.github/assets/screenshot-mobile-light.png" alt="Mobile Light Mode" width="45%">
  <img src="https://raw.githubusercontent.com/zhfahim/anchor/main/.github/assets/screenshot-mobile-dark.png" alt="Mobile Dark Mode" width="45%">
</div>

## Features

- **Offline First** - Read and edit your notes without a connection, and sync across devices when you are back online
- **Rich Text Editor** - Format notes with headings, lists, checklists, highlights, links and code, or type / to pick a format
- **Organization** - Organize notes with tags, colors and backgrounds, pin the important ones and archive the rest
- **Search** - Find notes by title, content or tag, archived notes included
- **Attachments** - Add images and audio to your notes
- **Reminders** - Get a notification on your phone at a set time, once or repeating
- **Note Sharing** - Share notes with other people on your server, as viewers or editors
- **Note History** - Read earlier versions of a note and restore any of them
- **Home Screen Widgets** - See your notes and reminders and check off items on iPhone and Android
- **Share to Anchor** - Save text, links and pictures from other apps on your phone
- **Import and Export** - Back up your full library, import and export Markdown, or bring notes over from Google Keep
- **AI Apps (MCP)** - Let an AI app read or edit your notes, off by default
- **Two-Factor Authentication** - Protect accounts with an authenticator app, and require it for admins or everyone
- **OIDC Authentication** - Sign in with providers such as Pocket ID, Authelia and Keycloak
- **Admin Panel** - Manage users, registration and sign-in settings
- **Languages** - Use Anchor in your language, with [translations](#translations) from the community

## Self-Hosting With Docker

The image runs on `linux/amd64` and `linux/arm64`.

### Option 1: Using Pre-built Image (Recommended)

1. **Create a `docker-compose.yml` file:**

   ```yaml
   services:
     anchor:
       image: ghcr.io/zhfahim/anchor:latest
       container_name: anchor
       restart: unless-stopped
       ports:
         - "3000:3000"
       volumes:
         - anchor_data:/data

   volumes:
     anchor_data:
   ```

2. **Start the container:**

   ```bash
   docker compose up -d
   ```

3. **Open the app:**
   Open http://localhost:3000 and create your account. The first account becomes the admin.

### Option 2: Building from Source

If you want to build from source or customize the image:

1. **Clone the project:**

   ```bash
   git clone https://github.com/zhfahim/anchor.git
   cd anchor
   ```

2. **Start the container:**

   ```bash
   docker compose up -d
   ```

   The `docker-compose.yml` file will build the image from source automatically.

### Pre-release (Beta) Image

To test upcoming features before they are released, use the `next` tag in place of `latest`:

```yaml
image: ghcr.io/zhfahim/anchor:next
```

> **Warning:** The `next` image is the newest release, including pre-releases, and may contain incomplete features or breaking changes. Do not use it in production. Back up your data before switching.

### Configuration

Anchor works without any configuration. To change a setting, add its variable to the `environment` section of your `docker-compose.yml`:

```yaml
services:
  anchor:
    environment:
      - APP_URL=https://notes.example.com
```

| Variable | Required | Default | Description |
|----------|----------|---------|-------------|
| `APP_URL` | No | `http://localhost:3000` | Base URL where Anchor is served. OIDC and [AI apps](#ai-apps-mcp) need the address people really open |
| `JWT_SECRET` | No | (auto-generated) | Auth token secret. Min 16 characters when set |
| `TOTP_ENCRYPTION_KEY` | No | (not set) | Turns on two-factor sign-in. Generate it with `openssl rand -base64 32`. See [Two-factor sign-in](#two-factor-sign-in) |
| `DATA_DIR` | No | `/data` | Data directory inside the container. See [Data storage](#data-storage) |
| `CORS_ORIGINS` | No | (allow all) | Comma-separated allowlist of CORS origins |
| `PG_HOST` | No | (empty) | External Postgres host (leave empty for embedded) |
| `PG_PORT` | No | `5432` | Postgres port |
| `PG_USER` | No | `anchor` | Postgres username |
| `PG_PASSWORD` | No | `password` | Postgres password |
| `PG_DATABASE` | No | `anchor` | Database name |
| `USER_SIGNUP` | No | (not set) | Sign up mode: `disabled`, `enabled`, or `review`. If not set, admins can control it via the admin panel |
| `MCP_ENABLED` | No | (not set) | Let AI apps connect: `true` or `false`. If not set, admins can control it via the admin panel. See [AI apps (MCP)](#ai-apps-mcp) |
| `OIDC_ENABLED` | No | (not set) | Enable OIDC authentication |
| `OIDC_PROVIDER_NAME` | No | `OIDC Provider` | Name shown on the sign-in button |
| `OIDC_ISSUER_URL` | When OIDC enabled | (not set) | Base URL of your OIDC provider |
| `OIDC_CLIENT_ID` | When OIDC enabled | (not set) | OIDC client ID |
| `OIDC_CLIENT_SECRET` | No | (not set) | OIDC client secret. Omit for public client (PKCE) |
| `DISABLE_INTERNAL_AUTH` | No | `false` | Hide the password sign-in form when OIDC is enabled (OIDC-only mode) |
| `OIDC_SYNC_SIGN_OUT` | No | `false` | Sign out of Anchor and the OIDC provider together (see [Signing out with the provider](#signing-out-with-the-provider)) |

### Data Storage

The database, uploads and generated JWT secret are stored in `/data`. To use a host directory instead of a named volume:

```yaml
volumes:
  - /path/to/anchor:/data
```

If you change `DATA_DIR`, mount the volume at that path.

### Running as a Non-root User

Anchor's services run as an unprivileged user by default. To run the whole container as a specific user, set `user`:

```yaml
services:
  anchor:
    user: "1000:1000"
```

The data directory must be owned by that user:

```bash
sudo chown -R 1000:1000 /path/to/anchor
```

### Updating

[Back up your server](#server-backup), then pull the new image:

```bash
docker compose pull
docker compose up -d
```

Database migrations run automatically. Downgrading is not supported; to return to an older version, restore a backup.

## Mobile App

The mobile app works with your Anchor server. Set up the server first, then sign in with its address.

### Android

<a href="https://play.google.com/store/apps/details?id=com.zhfahim.anchor"><img src="https://play.google.com/intl/en_us/badges/static/images/badges/en_badge_web_generic.png" alt="Get it on Google Play" height="80"></a>
<a href="https://github.com/zhfahim/anchor/releases/latest"><img src="https://raw.githubusercontent.com/Kunzisoft/Github-badge/main/get-it-on-github.png" alt="Get it on GitHub" height="80"></a>
<a href="https://apps.obtainium.imranr.dev/redirect?r=obtainium://app/%7B%22id%22:%22com%2Ezhfahim%2Eanchor%22,%22url%22:%22https://github%2Ecom/ZhFahim/anchor%22,%22author%22:%22ZhFahim%22,%22name%22:%22Anchor%20Notes%22,%22additionalSettings%22:%22%7B%5C%22about%5C%22:%5C%22Offline%20first,%20self%20hostable%20note%20taking%20application%2E%5C%22%7D%22%7D"><img src="https://raw.githubusercontent.com/zhfahim/anchor/main/.github/assets/badge_obtainium.png" alt="Get it on Obtainium" height="80"></a>

Each GitHub release has these APK files:

- **Universal APK** (`anchor-{version}.apk`) - Recommended for most users, works on all devices
- **Architecture-specific APKs** - Smaller file sizes for specific CPU architectures

### iPhone and iPad

<a href="https://apps.apple.com/app/id6829012070"><img src="https://developer.apple.com/assets/elements/badges/download-on-the-app-store.svg" alt="Download on the App Store" width="162"></a>

## OIDC Authentication

Anchor can sign people in through an OpenID Connect (OIDC) provider such as Pocket ID, Authelia, Authentik or Keycloak.

- Set it up with environment variables or in the admin panel
- OIDC-only mode turns off password sign-in
- Public and confidential clients both work
- Accounts are created on first sign-in, unless sign-up is disabled
- Existing accounts are linked by email when the provider marks the email as verified (`email_verified`)
- Sign-out can be synced with the provider, in both directions

### Setup

#### Web Callback URL

Add this redirect URI in your OIDC provider for web sign-in:

```
{APP_URL}/api/auth/oidc/callback
```

For example, if Anchor is at `https://notes.example.com`:

```
https://notes.example.com/api/auth/oidc/callback
```

#### Mobile Redirect URI

Add this redirect URI for the mobile app:

```
anchor://oidc/callback
```

Both public and confidential clients work. If your provider requires a client secret, set it on the server. The phone sends its sign-in code to the server, which redeems it, so the secret never leaves the server.

#### Environment Variables

Configure OIDC via environment variables in your `docker-compose.yml`. Pocket ID example:

```yaml
services:
  anchor:
    image: ghcr.io/zhfahim/anchor:latest
    environment:
      - OIDC_ENABLED=true
      - OIDC_PROVIDER_NAME=Pocket ID
      - OIDC_ISSUER_URL=https://pocketid.example.com
      - OIDC_CLIENT_ID=your-client-id
      - OIDC_CLIENT_SECRET=your-client-secret # Optional for public clients
      - DISABLE_INTERNAL_AUTH=false
      - OIDC_SYNC_SIGN_OUT=false
      - APP_URL=https://notes.example.com
```

#### Admin Panel

You can also set up OIDC in the admin panel (Admin → Sign-in → Single sign-on). When `OIDC_ENABLED`, `OIDC_ISSUER_URL` and `OIDC_CLIENT_ID` are all set, the environment variables are used instead.

### Signing Out With the Provider

Off by default. Turn it on with the *Sign out with* switch in the admin panel (Admin → Sign-in → Single sign-on), or with `OIDC_SYNC_SIGN_OUT=true` when OIDC is set up with environment variables. Then:

- Signing out of Anchor, on the web or a phone, also signs out of the provider.
- Signing out at the provider ends the Anchor sessions from that provider sign-in, on the web and on phones. This needs a provider that supports back-channel logout.

Sessions started with a password, or before this version of Anchor, are not affected. Keep it off if your provider ends its sessions often: every phone signed in through it would sign out with them.

Register these in your provider:

| What | Value |
|------|-------|
| Post-logout redirect URIs | `{APP_URL}/api/auth/oidc/callback` and `anchor://oidc/callback` |
| Back-channel logout URL | `{APP_URL}/api/auth/oidc/backchannel-logout` |

Provider notes:

- **Keycloak**: the post-logout redirect URIs default to the valid redirect URIs, so leave *Valid post logout redirect URIs* empty or set it to `+`. Set *Backchannel logout URL* and keep *Backchannel logout session required* on.
- **Authentik**: add both post-logout URIs as redirect URIs of the *Logout* type (2026.5 and later). Set the provider's invalidation flow to one with a *User Logout* stage, such as `default-invalidation-flow`; the default provider invalidation flow keeps the Authentik session. For back-channel logout, set *Logout URI* and choose *Back-channel* as the logout method. Without a signing key, Authentik signs logout tokens with the client secret, so Anchor needs the secret too.
- **Zitadel**: add both as *Post Logout URIs*. Without them, Zitadel shows an error and does not sign out. Set the back-channel logout URI on the app.
- **Pocket ID**: add both as *Logout Callback URLs*. Pocket ID calls the back-channel logout URL when it revokes access, not when someone signs out.
- **Entra ID**: uses the sign-in redirect URIs for sign-out too, and has no back-channel logout.
- **Authelia, Kanidm, Google, tsidp**: no sign-out support; leave the setting off.

On an iPhone, signing out shows the same system prompt as signing in, because the provider's page opens in a secure browser sheet. If the provider doesn't send the browser back, close the page: Anchor has already signed out.

### Troubleshooting

#### Private CA Certificates

If your provider's certificate is issued by a private CA, add the CA to both the server and the phone. For the server, mount the certificate and point `NODE_EXTRA_CA_CERTS` at it, then recreate the container:

```yaml
services:
  anchor:
    environment:
      - NODE_EXTRA_CA_CERTS=/usr/local/share/ca-certificates/root_ca.crt
    volumes:
      - ./certs/root_ca.crt:/usr/local/share/ca-certificates/root_ca.crt:ro
```

- **Android**: install the CA under *Settings → Security → Encryption & credentials → Install a certificate → CA certificate*.
- **iOS**: install the profile via *Settings → General → VPN & Device Management*, then enable trust for it in *Settings → General → About → Certificate Trust Settings*.

#### Mobile Sign-In Over `http://`

`http://` providers work in the mobile app. The phone opens the sign-in page at the address the provider lists in its discovery document, so that address must be reachable from the phone, not just from the server. The issuer URL must match the provider's own issuer value exactly.

#### Google

Google does not accept custom-scheme redirect URIs. Create a *Web application* OAuth client in Google Cloud Console with `{APP_URL}/api/auth/oidc/callback` as the redirect URI, and sign in through the Anchor web app or the installed PWA.

#### Multi-Factor Authentication

Set up MFA in your provider (TOTP, WebAuthn, push) and it applies to every sign-in through it. Accounts that also turned on Anchor's own [two-factor sign-in](#two-factor-sign-in) enter their code after the provider sign-in too.

## Two-Factor Sign-In

People who sign in with a password can turn on two-factor authentication in Settings with an authenticator app. Admins can require it for admins or for everyone (Admin → Sign-in → Two-factor).

- It needs `TOTP_ENCRYPTION_KEY`; without it, two-factor is hidden. Keep the key with your other secrets.
- An admin's requirement applies at the next sign-in.
- API tokens don't ask for a code and keep working after a password change. Regenerate the token in Settings if it may have leaked.
- Accounts that only sign in through OIDC rely on the provider's own two-factor.

### If the Key Is Lost or Changed

People with two-factor on can't sign in until the key is back. An admin can reset two-factor for them (Admin → People). If the admin can't sign in either, turn it off for that account in the database:

```sql
UPDATE "User" SET "totpSecretEnc" = NULL, "totpPendingSecretEnc" = NULL, "totpEnabledAt" = NULL,
  "totpLastStep" = NULL, "totpLastUsedAt" = NULL, "twoFactorFailedAttempts" = 0, "twoFactorLockedUntil" = NULL
  WHERE email = 'admin@example.com';
DELETE FROM "RecoveryCode" WHERE "userId" = (SELECT id FROM "User" WHERE email = 'admin@example.com');
```

## AI Apps (MCP)

Anchor has a built-in [MCP](https://modelcontextprotocol.io) server, so an AI app such as Claude can search, read and edit your notes when you ask it to. It is off until an admin turns it on (Admin → Sign-in → AI apps) or `MCP_ENABLED=true` is set.

1. Set `APP_URL` to the address people open Anchor at, for example `https://notes.example.com`. Apps on the internet, such as claude.ai, can only connect when that address is reachable over HTTPS.
2. Copy the address from Settings → AI apps. It is `APP_URL` followed by `/api/mcp`.
3. Add it to the AI app as a custom connector or remote MCP server. The app opens Anchor in your browser, where you sign in and choose what it may do: read and edit, or read only.

For example, in Claude Code:

```bash
claude mcp add --transport http anchor https://notes.example.com/api/mcp
```

Apps that can't open a browser can send your API token (Settings → API token) as a bearer token instead. The token's own access setting applies.

Good to know:

- An AI app sees your notes and the notes shared with you, like you do. It can move a note to the trash but never delete it for good, and every edit it makes keeps the earlier text in the note's history.
- Settings → AI apps lists the apps you allowed. Disconnect one there at any time.
- Changing your password, or anything else that signs you out everywhere, also disconnects your AI apps.
- If Anchor sits behind a reverse proxy, pass `/api` and `/.well-known` through to it like the rest of the site.

## Backup and Restore

Sign in to Anchor, go to **Settings**, scroll to **Import and export**, click **Export** and choose **Anchor backup (.zip)**.

The resulting `anchor-export-YYYY-MM-DD.zip` contains:

- `manifest.json` which includes the backup metadata, tags, notes, and attachment references in plain text
- the referenced attachments, stored within the `attachments` folder structure

To restore, go to the same section, click **Import** and pick that file. Import also takes Google Keep exports and Markdown files from Obsidian and Nextcloud Notes.

### Server Backup

To back up all accounts, save the database, uploads and JWT secret:

```bash
docker exec anchor pg_dump -U anchor -Fc anchor > anchor.dump
docker cp anchor:/data/uploads ./uploads
docker cp anchor:/data/.jwt_secret .
```

To restore, start a new installation of the same Anchor version and run:

```bash
docker exec -i anchor pg_restore -U anchor -d anchor --clean --if-exists < anchor.dump
docker cp ./uploads anchor:/data/
docker cp .jwt_secret anchor:/data/.jwt_secret
docker compose restart
```

If you use an external Postgres, back up that database instead. Keep `TOTP_ENCRYPTION_KEY` with your backup if you set one.

## Collecting Logs

Anchor never collects any data. To report a bug, collect the logs yourself and attach them to your report.

### From the Mobile App

1. Reproduce the issue.
2. Open Settings → Logs.
3. Tap **•••**, choose **Save to a file**, then attach the saved `.log` file to your bug report.

> Sensitive values are stripped before anything is written to the log file. This includes authorization headers, passwords, tokens, refresh tokens, secrets, and email addresses, which are always replaced with `***`.

Logs are stored locally on the device only (rolling, ~2 MB max).

### From the Server

Run this right after the problem happens:

```bash
docker logs anchor --tail 200
```

Read the output before you share it and remove anything private.

## Roadmap

Real-time collaboration is planned. To suggest a feature or vote for one, see the [issues](https://github.com/zhfahim/anchor/issues).

## Tech Stack

- **Backend**: NestJS, PostgreSQL, Prisma
- **Mobile**: Flutter (Android and iOS)
- **Web**: Next.js, TypeScript

## Contributing

Contributions are welcome. Please read the [contributing guide](.github/CONTRIBUTING.md) before you open an issue or a pull request. New features and large changes need an agreed issue first.

### Translations

Anchor can be translated into your language. [TRANSLATIONS.md](TRANSLATIONS.md) shows which languages exist and how complete they are, and the [contributing guide](.github/CONTRIBUTING.md#translations) explains how to add one.

## Community

Questions? Join us on [Discord](https://discord.gg/sAfqjy8EYK). Found a bug or have an idea? [Open an issue](https://github.com/zhfahim/anchor/issues/new/choose).

Found a security problem? Please report it privately, as the [security policy](.github/SECURITY.md) explains.

## Support

If you find Anchor useful, consider supporting its development:

[<img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy me a coffee" height="60">](https://www.buymeacoffee.com/zahid)

### Sponsors

Thank you to our sponsors. [Become a sponsor](https://buymeacoffee.com/zahid/membership).

<a href="https://github.com/heydabop"><img src="https://images.weserv.nl/?url=github.com/heydabop.png&w=96&h=96&fit=cover&mask=circle&output=png" width="48" height="48" alt="heydabop" title="heydabop"></a>

## License

This project is licensed under the GNU Affero General Public License v3.0 (AGPL v3) - see the [LICENSE](LICENSE) file for details.
