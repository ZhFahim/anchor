<div align="center">

<img src="https://raw.githubusercontent.com/zhfahim/anchor/main/web/public/icons/anchor_icon.png" alt="Anchor" width="120" height="120">

# Anchor

**An offline first, self hostable note taking application**

[![Version](https://img.shields.io/github/v/release/zhfahim/anchor?label=version&style=for-the-badge)](https://github.com/zhfahim/anchor/releases)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL%20v3-blue.svg?style=for-the-badge)](LICENSE)
[![Docker](https://img.shields.io/badge/Docker-Ready-2496ED.svg?style=for-the-badge&logo=docker)](https://github.com/zhfahim/anchor)
[![Discord](https://img.shields.io/discord/1487830114795257906?label=Discord&style=for-the-badge)](https://discord.gg/sAfqjy8EYK)

<a href="https://trendshift.io/repositories/18646" target="_blank"><img src="https://trendshift.io/api/badge/repositories/18646" alt="ZhFahim%2Fanchor | Trendshift" style="width: 250px; height: 55px;" width="250" height="55"/></a>

Anchor focuses on speed, privacy, simplicity, and reliability across mobile and web. Notes are stored locally, editable offline, and synced across devices when online.

<a href="https://play.google.com/store/apps/details?id=com.zhfahim.anchor"><img src="https://img.shields.io/badge/Get_it_on_Google_Play-000000?style=for-the-badge&logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNTYgMjgzIj48cGF0aCBmaWxsPSIjZWE0MzM1IiBkPSJNMTE5LjU1MyAxMzQuOTE2TDEuMDYgMjU5LjA2MWEzMi4xNCAzMi4xNCAwIDAgMCA0Ny4wNjIgMTkuMDcxbDEzMy4zMjctNzUuOTM0eiIvPjxwYXRoIGZpbGw9IiNmYmJjMDQiIGQ9Ik0yMzkuMzcgMTEzLjgxNEwxODEuNzE1IDgwLjc5bC02NC44OTggNTYuOTVsNjUuMTYyIDY0LjI4bDU3LjIxNi0zMi42N2EzMS4zNDUgMzEuMzQ1IDAgMCAwIDAtNTUuNTM3eiIvPjxwYXRoIGZpbGw9IiM0Mjg1ZjQiIGQ9Ik0xLjA2IDIzLjQ4N0EzMC42IDMwLjYgMCAwIDAgMCAzMS42MXYyMTkuMzI3YTMyLjMgMzIuMyAwIDAgMCAxLjA2IDguMTI0bDEyMi41NTUtMTIwLjk2NnoiLz48cGF0aCBmaWxsPSIjMzRhODUzIiBkPSJtMTIwLjQzNiAxNDEuMjc0bDYxLjI3OC02MC40ODNMNDguNTY0IDQuNTAzQTMyLjg1IDMyLjg1IDAgMCAwIDMyLjA1MSAwQzE3LjY0NC0uMDI4IDQuOTc4IDkuNTM0IDEuMDYgMjMuMzk5eiIvPjwvc3ZnPg%3D%3D" alt="Get it on Google Play"></a>
<a href="https://apps.obtainium.imranr.dev/redirect?r=obtainium://app/%7B%22id%22:%22com%2Ezhfahim%2Eanchor%22,%22url%22:%22https://github%2Ecom/ZhFahim/anchor%22,%22author%22:%22ZhFahim%22,%22name%22:%22Anchor%20Notes%22,%22additionalSettings%22:%22%7B%5C%22about%5C%22:%5C%22Offline%20first,%20self%20hostable%20note%20taking%20application%2E%5C%22%7D%22%7D"><img src="https://img.shields.io/badge/Get_it_on_Obtainium-483479?style=for-the-badge&logo=obtainium&logoColor=white" alt="Get it on Obtainium"></a>
<a href="https://testflight.apple.com/join/5982frnz"><img src="https://img.shields.io/badge/Join_the_beta_on_TestFlight-0D96F6?style=for-the-badge&logo=apple&logoColor=white" alt="Join the beta on TestFlight"></a>

</div>

## Features

- **Rich Text Editor** - Create and edit notes with powerful formatting (bold, italic, underline, highlights, headings, lists, checkboxes), or type / to pick a format
- **Offline First** - All edits work offline with local database
- **Note Sharing** - Share notes with other users (viewer or editor)
- **Note History** - Read earlier versions of a note and put one back
- **Tags System** - Organize notes with custom tags and colors
- **Attachments** - Attach images and audio to notes
- **Note Backgrounds** - Customize notes with solid colors and patterns
- **Pin Notes** - Pin important notes for quick access
- **Archive Notes** - Archive notes for later reference
- **Reminders** - Set a time on any note and get a notification on your phone, once or repeating
- **Search** - Search notes locally by title or content, archived notes included
- **Share to Anchor** - Save text, links and pictures from other apps on your phone
- **Trash** - Soft delete notes with recovery period
- **Automatic Sync** - Sync changes across devices when online
- **Import & Export** - Back up your full library, move notes in and out as plain Markdown, or bring them over from Google Keep
- **Home Screen Widget** - Quick access to your notes from the Android home screen
- **Admin Panel** - User management, registration control, and system statistics
- **OIDC Authentication** - Sign in with OpenID Connect providers (Pocket ID, Authelia, Keycloak, etc.)

## Screenshots

### Web App

<div align="center">
  <img src="https://raw.githubusercontent.com/zhfahim/anchor/main/.github/assets/screenshot-web-light.png" alt="Web Light Mode" width="45%">
  <img src="https://raw.githubusercontent.com/zhfahim/anchor/main/.github/assets/screenshot-web-dark.png" alt="Web Dark Mode" width="45%">
</div>

### Mobile App

<div align="center">
  <img src="https://raw.githubusercontent.com/zhfahim/anchor/main/.github/assets/screenshot-mobile-light.png" alt="Mobile Light Mode" width="45%">
  <img src="https://raw.githubusercontent.com/zhfahim/anchor/main/.github/assets/screenshot-mobile-dark.png" alt="Mobile Dark Mode" width="45%">
</div>

## Self Hosting With Docker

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

2. **(Optional) Configure environment:**
   Add environment variables to the `environment` section. Most users can skip this step - defaults work out of the box.

   Available options:
   | Variable | Required | Default | Description |
   |----------|----------|---------|-------------|
   | `APP_URL` | No | `http://localhost:3000` | Base URL where Anchor is served |
   | `JWT_SECRET` | No | (auto-generated) | Auth token secret. Min 16 characters when set |
   | `DATA_DIR` | No | `/data` | Root directory for persisted uploads |
   | `CORS_ORIGINS` | No | (allow all) | Comma-separated allowlist of CORS origins |
   | `PG_HOST` | No | (empty) | External Postgres host (leave empty for embedded) |
   | `PG_PORT` | No | `5432` | Postgres port |
   | `PG_USER` | No | `anchor` | Postgres username |
   | `PG_PASSWORD` | No | `password` | Postgres password |
   | `PG_DATABASE` | No | `anchor` | Database name |
   | `USER_SIGNUP` | No | (not set) | Sign up mode: `disabled`, `enabled`, or `review`. If not set, admins can control it via the admin panel |
   | `OIDC_ENABLED` | No | (not set) | Enable OIDC authentication |
   | `OIDC_PROVIDER_NAME` | No | `"OIDC Provider"` | Display name for the login button |
   | `OIDC_ISSUER_URL` | When OIDC enabled | (not set) | Base URL of your OIDC provider |
   | `OIDC_CLIENT_ID` | When OIDC enabled | (not set) | OIDC client ID |
   | `OIDC_CLIENT_SECRET` | No | (not set) | OIDC client secret. Omit for public client (PKCE) |
   | `DISABLE_INTERNAL_AUTH` | No | `false` | Hide local login form when OIDC is enabled (OIDC-only mode) |

3. **Start the container:**

   ```bash
   docker compose up -d
   ```

4. **Access the app:**
   Open http://localhost:3000

### Pre-release (Beta) Image

To test upcoming features before they are officially released, use the `next` tag:

```yaml
services:
  anchor:
    image: ghcr.io/zhfahim/anchor:next
    container_name: anchor
    restart: unless-stopped
    ports:
      - "3000:3000"
    volumes:
      - anchor_data:/data

volumes:
  anchor_data:
```

> **Warning:** The `next` image is built from the `next` branch and may contain incomplete features or breaking changes. Do not use it in production. Back up your data before switching.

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

## Mobile App

The mobile app works with your Anchor server. Set up the server first, then sign in with its address.

### Android

<a href="https://play.google.com/store/apps/details?id=com.zhfahim.anchor"><img src="https://play.google.com/intl/en_us/badges/static/images/badges/en_badge_web_generic.png" alt="Get it on Google Play" height="80"></a>
<a href="https://github.com/zhfahim/anchor/releases/latest"><img src="https://raw.githubusercontent.com/Kunzisoft/Github-badge/main/get-it-on-github.png" alt="Get it on GitHub" height="80"></a>
<a href="https://apps.obtainium.imranr.dev/redirect?r=obtainium://app/%7B%22id%22:%22com%2Ezhfahim%2Eanchor%22,%22url%22:%22https://github%2Ecom/ZhFahim/anchor%22,%22author%22:%22ZhFahim%22,%22name%22:%22Anchor%20Notes%22,%22additionalSettings%22:%22%7B%5C%22about%5C%22:%5C%22Offline%20first,%20self%20hostable%20note%20taking%20application%2E%5C%22%7D%22%7D"><img src="/.github/assets/badge_obtainium.png" alt="Get it on Obtainium" height="80"></a>

Each GitHub release has these APK files:

- **Universal APK** (`anchor-{version}.apk`) - Recommended for most users, works on all devices
- **Architecture-specific APKs** - Smaller file sizes for specific CPU architectures

### iPhone and iPad

The iOS app is in beta on TestFlight. Install [TestFlight](https://apps.apple.com/app/testflight/id899247664) from the App Store, then open the [Anchor beta link](https://testflight.apple.com/join/5982frnz) on your iPhone or iPad.

## OIDC Authentication

Anchor supports OpenID Connect (OIDC) authentication for simplified credential management and streamlined multi-user deployments.

### Features

- Support for standard OIDC providers (Pocket ID, Authelia, Authentik, Keycloak, etc.)
- Configuration via environment variables or admin settings UI
- OIDC only mode: disable local username/password login
- Support for public and confidential OIDC clients (public uses PKCE, no client secret)
- Auto create users on first login (if user signup is not disabled)
- Auto link existing users by email
- Signing out of the mobile app ends the provider session too (RP-initiated logout)

### Configuration

#### Mobile app

Add this redirect URI in your OIDC provider:

```
anchor://oidc/callback
```

The mobile app runs the browser part of the authorization-code + PKCE flow itself, then sends the authorization code to your Anchor server, which performs the token exchange with its configured credentials. Because the exchange happens server-side, **both public (no secret) and confidential (client secret) clients work** — providers that only accept confidential clients (e.g. TSIDP) are supported as long as `OIDC_CLIENT_SECRET` is set on the server. The client secret never ships inside the app.

Signing out of the app also ends your provider session. Providers that require a registered post-logout redirect URI (Authentik, Keycloak, Azure/Entra) need the same URI allowlisted for logout:

```
anchor://oidc/callback
```

#### Required Callback URL (Web)

When configuring your OIDC provider for web login, add this callback/redirect URL:

```
{APP_URL}/api/auth/oidc/callback
```

For example, if your Anchor instance is at `https://notes.example.com`, the callback URL would be:

```
https://notes.example.com/api/auth/oidc/callback
```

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
      - APP_URL=https://notes.example.com
```

#### Admin UI Configuration

Alternatively, configure OIDC in the admin panel (Admin → Sign-in → Single sign-on) when the three env vars are not all set.

### Troubleshooting

#### Private CA certificates (#150)

If your OIDC provider's TLS certificate is issued by a private CA, the Anchor **server** fails to reach it:

```
[OidcClientService] [TypeError: fetch failed] {
  [cause]: Error: unable to get local issuer certificate (code: UNABLE_TO_GET_ISSUER_CERT_LOCALLY)
}
```

Node only trusts the system store, so mount the CA certificate and point `NODE_EXTRA_CA_CERTS` at it:

```yaml
services:
  anchor:
    environment:
      - NODE_EXTRA_CA_CERTS=/usr/local/share/ca-certificates/root_ca.crt
    volumes:
      - ./certs/root_ca.crt:/usr/local/share/ca-certificates/root_ca.crt:ro
```

`NODE_EXTRA_CA_CERTS` is read at startup, so recreate the container after changing it. Node's usual hostname checks stay enabled; this only adds the CA to the trust list.

Mobile apps and browsers need their own trust configuration:
- **Android**: install your CA under *Settings → Security → Encryption & credentials → Install a certificate → CA certificate*. The app's network security config already trusts user-installed CAs, so AppAuth's OIDC requests honor it.
- **iOS**: install the CA profile via *Settings → General → VPN & Device Management*, then enable full trust for it in *Settings → General → About → Certificate Trust Settings*.

#### Mobile sign-in crashes with an `http://` or malformed issuer (#250)

The Android app used to crash (a fatal native error no dialog could catch) whenever the issuer URL did not parse as a strict `https://` address — this includes `http://` issuers, an issuer entered without a scheme, and an issuer pasted with leading/trailing whitespace. The last one is easy to miss: the web flow keeps working (Node strips the space), so only Android users crash. The app now normalizes the issuer and shows a normal sign-in error instead of crashing, and `http://` issuers work over cleartext.

If sign-in still fails, check that the issuer URL in the Anchor OIDC settings is reachable from the phone (not just from the server) and that it exactly matches the provider's own issuer value.

#### Google as the provider (#80)

Google does not accept custom-scheme redirect URIs like `anchor://oidc/callback`. For Google accounts:

- Use the **web** flow: create a *Web application* OAuth client in Google Cloud Console with `{APP_URL}/api/auth/oidc/callback` as the redirect URI, and sign in through the Anchor web app (or the installed PWA).
- The native mobile app cannot use Google OAuth clients of type *Android* with Anchor's fixed `anchor://` scheme, because Google requires a client-specific reverse-DNS redirect scheme per application.

#### Multi-factor authentication (#194)

Anchor delegates authentication to your OIDC provider, so MFA/2FA is enforced by the provider, not by Anchor. Configure MFA (TOTP, WebAuthn, push) in Authentik/Keycloak/Pocket ID and it applies to Anchor sign-ins automatically. The mobile app shows the provider's MFA prompts in the embedded browser tab, so no extra setup is needed.

## Backup and Restore

Log into your Anchor deployment, go to **Settings**, scroll to **Import and export**, click **Export** and choose **Anchor backup (.zip)**.

The resulting `anchor-export-YYYY-MM-DD.zip` contains:

- `manifest.json` which includes the backup metadata, tags, notes, and attachment references in plain text
- the referenced attachments, stored within the `attachments` folder structure

To restore, go to the same section, click **Import** and pick that file. Import also takes Google Keep exports and Markdown files from Obsidian and Nextcloud Notes.

## Troubleshooting & Collecting Logs

Anchor never collects any data. When you need to report a bug, you can collect logs yourself and share them with the maintainer.

**Mobile app**

1. Reproduce the issue.
2. Open Settings → Logs.
3. Tap **•••**, choose **Save to a file**, then attach the saved `.log` file to your bug report.

> Sensitive values are stripped before anything is written to the log file. This includes authorization headers, passwords, tokens, refresh tokens, secrets, and email addresses, which are always replaced with `***`.

Logs are stored locally on the device only (rolling, ~2 MB max).

## Roadmap

Future planned features:

- Real-time collaboration

## Tech Stack

- **Backend**: Nest.js, PostgreSQL, Prisma
- **Mobile**: Flutter (Android and iOS)
- **Web**: Next.js, TypeScript

## Contributing

Contributions are welcome. Please read the [contributing guide](.github/CONTRIBUTING.md) before you open an issue or a pull request. New features and large changes need an agreed issue first.

### Translations

Anchor can be translated into your language. [TRANSLATIONS.md](TRANSLATIONS.md) shows which languages exist and how complete they are, and the [contributing guide](.github/CONTRIBUTING.md#translations) explains how to add one.

## Community

Questions? Join us on [Discord](https://discord.gg/sAfqjy8EYK). Found a bug or have an idea? [Open an issue](https://github.com/zhfahim/anchor/issues/new/choose).

## Support

If you find Anchor useful, consider supporting its development:

[<img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy me a coffee" height="60">](https://www.buymeacoffee.com/zahid)

### Sponsors

Thank you to our sponsors. [Become a sponsor](https://buymeacoffee.com/zahid/membership).

<a href="https://github.com/heydabop"><img src="https://images.weserv.nl/?url=github.com/heydabop.png&w=96&h=96&fit=cover&mask=circle&output=png" width="48" height="48" alt="heydabop" title="heydabop"></a>

## License

This project is licensed under the GNU Affero General Public License v3.0 (AGPL v3) - see the [LICENSE](LICENSE) file for details.
