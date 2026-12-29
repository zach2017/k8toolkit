// Browser tests of the complete demonstration. They follow the journey in
// docs/22-Single-Sign-On.md: public page, redirect to Keycloak, sign-in,
// single sign-on into a second application, roles, logout, and an API that
// answers 401 instead of redirecting.
//
// Passwords are read from the environment and typed into Keycloak's own login
// form only. They are never written to a file or printed.
const { test, expect } = require('@playwright/test');

const HOME = process.env.TK_E2E_HOME_URL || 'https://home.demo.local';
const ADMIN = process.env.TK_E2E_ADMIN_URL || 'https://admin.demo.local';
const API = process.env.TK_E2E_API_URL || 'https://api.demo.local';
const REALM = process.env.TK_E2E_REALM || 'demorealm';
const LOGIN_PAGE = new RegExp(`/realms/${REALM}/protocol/openid-connect/auth`);

function password(name) {
  const value = process.env[name];
  test.skip(!value, `${name} is not set (see tests/e2e/README.md)`);
  return value;
}

async function signIn(page, user, secret) {
  await expect(page).toHaveURL(LOGIN_PAGE);
  await page.locator('#username').fill(user);
  await page.locator('#password').fill(secret);
  await page.locator('#kc-login').click();
}

test('the home page is public', async ({ page }) => {
  const response = await page.goto(HOME + '/');
  expect(response.status()).toBe(200);
  await expect(page.locator('h1')).toHaveText('Welcome');
  expect(page.url()).not.toMatch(LOGIN_PAGE);
});

test('a protected page sends the browser to the Keycloak login page', async ({ page }) => {
  await page.goto('/profile');
  await expect(page).toHaveURL(LOGIN_PAGE);
  await expect(page.locator('#username')).toBeVisible();
});

test('a user can sign in and sees the own profile', async ({ page }) => {
  const secret = password('TK_E2E_USER_PASSWORD');
  await page.goto('/profile');
  await signIn(page, 'user1', secret);
  await expect(page.locator('h1')).toHaveText('Your profile');
  await expect(page.locator('#main')).toContainText('user1');
});

test('a wrong password does not sign in', async ({ page }) => {
  await page.goto('/profile');
  await signIn(page, 'user1', 'this-is-not-the-password');
  await expect(page).toHaveURL(/login-actions|openid-connect/);
  await expect(page.locator('#username, #kc-login')).not.toHaveCount(0);
});

test('one sign-in opens the administration too (single sign-on)', async ({ page }) => {
  const secret = password('TK_E2E_ADMIN_PASSWORD');
  await page.goto('/profile');
  await signIn(page, 'admin', secret);
  await expect(page.locator('h1')).toHaveText('Your profile');
  // The second application must not ask for the password again.
  await page.goto(ADMIN + '/dashboard');
  await expect(page.locator('h1')).toHaveText('Application health');
  await expect(page.locator('#password')).toHaveCount(0);
});

test('a user without the admin role is refused by the administration', async ({ page }) => {
  const secret = password('TK_E2E_USER_PASSWORD');
  await page.goto('/profile');
  await signIn(page, 'user1', secret);
  await expect(page.locator('h1')).toHaveText('Your profile');
  const response = await page.goto(ADMIN + '/dashboard');
  expect(response.status()).toBe(403);
  await expect(page.locator('h1')).toHaveText('Access denied');
});

test('signing out ends the session in Keycloak too', async ({ page }) => {
  const secret = password('TK_E2E_USER_PASSWORD');
  await page.goto('/profile');
  await signIn(page, 'user1', secret);
  await expect(page.locator('h1')).toHaveText('Your profile');
  await page.locator('form[action$="/logout"] button').click();
  await page.waitForLoadState('networkidle');
  // A protected page asks for the password again: the Keycloak session is gone.
  await page.goto('/profile');
  await expect(page).toHaveURL(LOGIN_PAGE);
  await expect(page.locator('#password')).toBeVisible();
});

test('the API answers 401 without a token and never redirects to a login page', async ({ request }) => {
  const response = await request.get(API + '/api/profile', { maxRedirects: 0 });
  expect(response.status()).toBe(401);
  expect(response.headers()['location']).toBeUndefined();
});

test('the API rejects a token that was not issued by Keycloak', async ({ request }) => {
  const response = await request.get(API + '/api/profile', {
    maxRedirects: 0,
    headers: { Authorization: 'Bearer not.a.real-token' },
  });
  expect(response.status()).toBe(401);
});

test('the public API path needs no token', async ({ request }) => {
  const response = await request.get(API + '/api/hello');
  expect(response.status()).toBe(200);
});
