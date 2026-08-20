const { chromium } = require('playwright');

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  
  const consoleMessages = [];
  const pageErrors = [];
  
  page.on('console', msg => {
    consoleMessages.push({ type: msg.type(), text: msg.text() });
  });
  
  page.on('pageerror', err => {
    pageErrors.push(err.message);
  });
  
  await page.goto('http://127.0.0.1:8011/bin/dom.html', { waitUntil: 'networkidle' });
  
  // Wait a bit for any delayed errors
  await page.waitForTimeout(3000);
  
  // Check what's actually rendered
  const bodyHTML = await page.evaluate(() => document.body.innerHTML.substring(0, 2000));
  const bodyStyle = await page.evaluate(() => window.getComputedStyle(document.body).backgroundColor);
  
  console.log('=== PAGE ERRORS ===');
  pageErrors.forEach(e => console.log(e));
  console.log('=== CONSOLE MESSAGES ===');
  consoleMessages.slice(0, 20).forEach(m => console.log(`[${m.type}] ${m.text}`));
  console.log('=== BODY HTML (first 2000 chars) ===');
  console.log(bodyHTML);
  console.log('=== BODY BACKGROUND ===');
  console.log(bodyStyle);
  
  await browser.close();
})();
