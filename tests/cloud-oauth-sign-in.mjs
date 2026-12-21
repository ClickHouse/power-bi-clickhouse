// Signs in at LOGIN_URI as CLICKHOUSE_OAUTH_USER/PASSWORD in headless Chrome and prints the redirect URL.
import { chromium } from 'playwright-core';

const redirectUri = 'https://oauth.powerbi.com/views/oauthredirect.html';
const timeout = 30_000;
const user = process.env.CLICKHOUSE_OAUTH_USER;
const password = process.env.CLICKHOUSE_OAUTH_PASSWORD;
if (!user || !password) throw new Error('CLICKHOUSE_OAUTH_USER or CLICKHOUSE_OAUTH_PASSWORD is not set');
const login = new URL(process.env.LOGIN_URI);

// No traces, videos or screenshots: they would record the password. oauth.powerbi.com is made unresolvable, so the
// code is read from the redirect without loading Power BI's page.
// BROWSER_CHANNEL=chromium uses Playwright's Chromium instead of the installed Chrome; HEADED=1 shows the window.
const channel = process.env.BROWSER_CHANNEL || 'chrome';
const browser = await chromium.launch({ channel, headless: !process.env.HEADED, args: ['--host-resolver-rules=MAP oauth.powerbi.com ~NOTFOUND'] });
try {
  const page = await browser.newPage();
  page.setDefaultTimeout(timeout);
  try {
    console.error(`Signing in at ${login.host}`);
    await page.goto(login.href);
    const email = page.locator('input[name="username"]');
    await email.fill(user);
    await email.press('Enter');
    const passwordInput = page.locator('input[type="password"]');
    await passwordInput.fill(password);
    const redirect = page.waitForRequest((request) => request.url().startsWith(`${redirectUri}?`), { timeout: 2 * timeout });
    redirect.catch(() => {}); // Awaited below, unless the next step fails.
    await passwordInput.press('Enter');
    // The approval page appears until the user has approved the client once.
    page.getByRole('button', { name: /^(allow|accept|authorize)/i }).first().click().catch(() => {});
    process.stdout.write((await redirect).url());
  } catch (error) {
    // Headings, buttons and alerts tell the step and the reason; field values are left out.
    const where = await page.title().then((title) => `${new URL(page.url()).host}, "${title}"`).catch(() => 'unknown page');
    const texts = await page.locator('h1, h2, button, [role="alert"], [id^="error-element"]').filter({ visible: true })
      .allInnerTexts().catch(() => []);
    const shown = texts.map((text) => text.trim()).filter(Boolean).join(' | ');
    throw new Error(`The sign-in did not finish (${where}): ${error.message.split('\n')[0]}\nThe page shows: ${shown}`);
  }
} finally {
  await browser.close();
}
