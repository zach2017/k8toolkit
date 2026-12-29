# Browser tests (Playwright)

These tests drive a real browser through the complete demonstration: the public
home page, the redirect to Keycloak, sign-in, single sign-on into a second
application, roles, logout, and an API that answers `401` instead of sending a
program to a login page.

**What they are like:** a mystery shopper in the grocery store. The shopper
walks in through the front door, shows a membership card at the desk, visits
two departments, tries a door marked "staff only", and leaves again. The
scripts in `scripts/31-sso` test the same journey with `curl`; these tests do
it with a real browser.

## Status

These tests were written against the pages of the demonstration applications
but **were not run before delivery**: they need a running demonstration, a
browser and Node.js packages from the internet. See `TEST-RESULTS.md`.

## What you need

- A running demonstration: `run-complete-demo` and `configure-demo-hosts`
  (the host names must resolve on this computer).
- Node.js 20 or newer.
- Playwright 1.66.1 (pinned in `package.json`) and one browser. Installing
  them is your decision; the toolkit never installs software by itself:

  ```bash
  cd tests/e2e
  npm install
  npx playwright install chromium
  ```

## Settings

Everything is read from the environment. Nothing is stored in a file.

| Variable | Meaning | Default |
|---|---|---|
| `TK_E2E_BASE_URL` | Web client | none (required) |
| `TK_E2E_HOME_URL` | Public home page | `https://home.demo.local` |
| `TK_E2E_ADMIN_URL` | Administration | `https://admin.demo.local` |
| `TK_E2E_API_URL` | API | `https://api.demo.local` |
| `TK_E2E_REALM` | Keycloak realm | `demorealm` |
| `TK_E2E_USER_PASSWORD` | Password of `user1` | none (tests that need it are skipped) |
| `TK_E2E_ADMIN_PASSWORD` | Password of `admin` | none (tests that need it are skipped) |
| `TK_E2E_INSECURE` | `1` accepts the demonstration's self-signed certificate | off |

The demonstration passwords live in the Secret `keycloak-demo-users`. Read them
straight into the environment, so that they never appear on the screen or in
the shell history:

```bash
export TK_E2E_BASE_URL=https://app.demo.local
export TK_E2E_USER_PASSWORD="$(kubectl get secret keycloak-demo-users --namespace identity --output go-template='{{index .data "user1" | base64decode}}')"
export TK_E2E_ADMIN_PASSWORD="$(kubectl get secret keycloak-demo-users --namespace identity --output go-template='{{index .data "admin" | base64decode}}')"
```

```powershell
$env:TK_E2E_BASE_URL = 'https://app.demo.local'
$env:TK_E2E_USER_PASSWORD = kubectl get secret keycloak-demo-users --namespace identity --output go-template='{{index .data \"user1\" | base64decode}}'
$env:TK_E2E_ADMIN_PASSWORD = kubectl get secret keycloak-demo-users --namespace identity --output go-template='{{index .data \"admin\" | base64decode}}'
```

`TK_E2E_INSECURE=1` switches off the certificate check **of the test browser
only**. Use it for a local demonstration with its self-signed certificate, and
never against anything else. The better way is to trust the demonstration's
certificate authority on your computer (see `docs/30-Certificate-Management.md`).

## Run

```bash
cd tests/e2e
npx playwright test            # all tests
npx playwright test -g "single sign-on"
```

Or through the toolkit, which records the result with the other suites:
`scripts/42-testing/run-sso-tests` prints where the browser tests are, and
`run-all-tests` lists them as NOT RUN when Playwright is not installed.

Reports are written to `output/test-results/e2e-report/`. Screenshots and
traces are kept only for failed tests; they can show pages after sign-in, so
treat them as internal.

## The tests

| Test | What it proves |
|---|---|
| the home page is public | Anonymous visitors reach `java-home` without a login page |
| a protected page sends the browser to the Keycloak login page | Interactive login is started by the application, not by Istio |
| a user can sign in and sees the own profile | Authorization Code flow with PKCE works end to end |
| a wrong password does not sign in | Keycloak refuses and stays on its login page |
| one sign-in opens the administration too | Single sign-on: the second application does not ask again |
| a user without the admin role is refused | Role-based access: `403`, not a redirect loop |
| signing out ends the session in Keycloak too | Logout reaches the identity provider |
| the API answers 401 without a token | APIs never redirect programs to HTML login pages |
| the API rejects a token that was not issued by Keycloak | Signature validation |
| the public API path needs no token | The public rule is narrow: only `/api/hello` |
