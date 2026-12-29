// Settings for the browser tests. Everything comes from the environment, so
// that no host name and no password is stored in the project.
//
//   TK_E2E_BASE_URL    web client, for example https://app.demo.local   (required)
//   TK_E2E_HOME_URL    public home page      (default: https://home.demo.local)
//   TK_E2E_ADMIN_URL   administration        (default: https://admin.demo.local)
//   TK_E2E_API_URL     API                   (default: https://api.demo.local)
//   TK_E2E_INSECURE=1  accept the demonstration's self-signed certificate.
//                      Off by default: only use it for a local demonstration.
const { defineConfig, devices } = require('@playwright/test');

module.exports = defineConfig({
  testDir: './tests',
  timeout: 60000,
  retries: 0,
  workers: 1,
  reporter: [['list'], ['html', { open: 'never', outputFolder: '../../output/test-results/e2e-report' }]],
  outputDir: '../../output/test-results/e2e-artifacts',
  use: {
    baseURL: process.env.TK_E2E_BASE_URL,
    ignoreHTTPSErrors: process.env.TK_E2E_INSECURE === '1',
    // Screenshots and traces can show pages after sign-in: keep them only for failures.
    screenshot: 'only-on-failure',
    trace: 'retain-on-failure',
  },
  projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'] } }],
});
