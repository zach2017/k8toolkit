#!/usr/bin/env node
/*
 * browser-test.js - open learn/quiz.html and learn/tutorial.html in a real (headless) browser
 * and check that they do what they promise.
 *
 * What is checked: the pages load nothing from the network, the score is kept in local storage
 * and survives a reload, 75% is the line for the certificate (one answer below: none), the
 * certificate prints on one page and downloads as a picture, every hint shows commands typed by
 * hand and never a toolkit script, the Docker/Podman switch, the keyboard, a phone-sized window,
 * and that the quiz and the tutorial link to each other correctly.
 *
 * Usage:
 *   node tests/learn/browser-test.js [--record] [--screenshots DIR]
 *     --record            write tests/results/suites/learn.tsv and learn.status
 *     --screenshots DIR   save pictures of the pages into DIR
 *
 * Needs: Node.js 20 or newer, the "playwright" package with its Chromium, and python3 with PyYAML
 * for the build check. Nothing is installed by this test: when Playwright is missing, the browser
 * checks are reported as NOT RUN and the exit code is 0.
 *   npm install playwright && npx playwright install chromium     (once, your decision)
 *
 * Exit codes: 0 = no check failed, 1 = at least one check failed, 2 = wrong usage.
 */
'use strict';

const fs = require('fs');
const os = require('os');
const path = require('path');
const cp = require('child_process');
const { pathToFileURL } = require('url');

const ROOT = path.resolve(__dirname, '..', '..');
const QUIZ = path.join(ROOT, 'learn', 'quiz.html');
const TUTORIAL = path.join(ROOT, 'learn', 'tutorial.html');
const KEY = 'k8s-toolkit-quiz-v1';
// The same list as TOOLS in tools/build-learn.py.
const TOOLS = /^(kubectl|helm|kind|az|docker|podman|istioctl|kubelogin|cmctl|curl|jq|openssl|sha256sum|base64|od|grep|sort|tail|head|cat|rm|ls|echo|printf|umask|export|history|xargs|nslookup|wget|stty|read|unset)\b/;

const args = process.argv.slice(2);
let record = false;
let shots = null;
for (let i = 0; i < args.length; i++) {
  if (args[i] === '--record') { record = true; }
  else if (args[i] === '--screenshots' && args[i + 1]) { shots = path.resolve(args[++i]); }
  else if (args[i] === '--help' || args[i] === '-h') {
    console.log('Usage: node tests/learn/browser-test.js [--record] [--screenshots DIR]');
    process.exit(0);
  } else { console.error('Unknown argument: ' + args[i]); process.exit(2); }
}

const rows = [];
function report(name, result, detail) {
  rows.push([name, result, detail || '']);
  console.log((result + '        ').slice(0, 8) + ' ' + name + (detail ? '  (' + detail + ')' : ''));
}
async function check(name, fn) {
  try { report(name, 'PASS', await fn()); }
  catch (e) { report(name, 'FAIL', String(e && e.message ? e.message : e).split('\n')[0].slice(0, 300)); }
}
function must(condition, message) { if (!condition) { throw new Error(message); } }

function findPython() {
  for (const name of [process.env.PYTHON, 'python3', 'python'].filter(Boolean)) {
    const r = cp.spawnSync(name, ['-c', 'import yaml'], { encoding: 'utf8' });
    if (r.status === 0) { return name; }
  }
  return null;
}
function onPath(tool) {
  const r = cp.spawnSync(tool, ['--help'], { encoding: 'utf8' });
  return !r.error;
}

// ------------------------------------------------------------------ helpers for the quiz page
async function openQuiz(context, hash) {
  const page = await context.newPage();
  page.outside = [];
  page.problems = [];
  page.on('request', (r) => { if (!/^(file|data|blob):/.test(r.url())) { page.outside.push(r.url()); } });
  page.on('pageerror', (e) => page.problems.push(String(e)));
  page.on('console', (m) => { if (m.type() === 'error') { page.problems.push(m.text()); } });
  await page.addInitScript(() => { window.print = () => { window.__printed = (window.__printed || 0) + 1; }; });
  await page.goto(pathToFileURL(QUIZ).href + (hash || ''));
  await page.waitForSelector('form[data-form="setup"]');
  return page;
}
async function stored(page) {
  return page.evaluate((k) => JSON.parse(window.localStorage.getItem(k) || 'null'), KEY);
}
async function startRound(page, mode, name) {
  if (name !== undefined) { await page.fill('#name', name); }
  await page.check('input[name="mode"][value="' + mode + '"]');
  await page.click('form[data-form="setup"] button[type="submit"]');
  await page.waitForSelector('[data-act="answer"]');
}
// Answer every question of the running round; the first `right` ones correctly.
async function playRound(page, right) {
  let n = 0;
  for (;;) {
    await page.waitForSelector('[data-act="answer"]:not([disabled])');
    await page.click('[data-act="answer"][data-index="' + (n < right ? 0 : 1) + '"]');
    n += 1;
    await page.waitForSelector('#feedback');
    if (await page.$('[data-act="finish"]')) { await page.click('[data-act="finish"]'); break; }
    await page.click('[data-act="next"]');
  }
  await page.waitForSelector('h1');
  return n;
}
function pngSize(file) {
  const b = fs.readFileSync(file);
  must(b.slice(0, 8).toString('hex') === '89504e470d0a1a0a', 'the download is not a PNG file');
  return { width: b.readUInt32BE(16), height: b.readUInt32BE(20), bytes: b.length };
}
async function shot(page, name, full) {
  if (!shots) { return; }
  fs.mkdirSync(shots, { recursive: true });
  await page.screenshot({ path: path.join(shots, name + '.png'), fullPage: !!full });
}

// ------------------------------------------------------------------ the checks
async function main() {
  // ---- the build tool
  const python = findPython();
  if (!python) {
    report('The three files match their source (tools/build-learn.py --check)', 'NOT RUN', 'python3 with PyYAML was not found');
  } else {
    await check('The three files match their source (tools/build-learn.py --check)', async () => {
      const r = cp.spawnSync(python, [path.join(ROOT, 'tools', 'build-learn.py'), '--check'], { encoding: 'utf8' });
      must(r.status === 0, (r.stderr || r.stdout).trim().split('\n')[0]);
      return r.stdout.trim().replace(/^OK: /, '');
    });
    const tools = ['kubectl', 'helm', 'docker'].filter(onPath);
    const name = 'Every kubectl, helm and docker line exists in the installed tools: sub-commands and flags (--verify-tools)';
    if (tools.includes('kubectl') && tools.includes('helm')) {
      await check(name, async () => {
        const r = cp.spawnSync(python, [path.join(ROOT, 'tools', 'build-learn.py'), '--check', '--verify-tools'], { encoding: 'utf8' });
        must(r.status === 0, (r.stderr || r.stdout).trim().split('\n').slice(0, 3).join(' / '));
        const v = (tool, a) => (cp.spawnSync(tool, a, { encoding: 'utf8' }).stdout || '').trim().split('\n')[0];
        const ok = r.stdout.split('\n').find((l) => l.startsWith('OK: ') && l.includes('command lines')) || '';
        const skipped = r.stdout.split('\n').filter((l) => l.startsWith('NOT CHECKED')).map((l) => l.replace('NOT CHECKED: ', '')).join(' ');
        return ok.replace(/^OK: /, '').replace(/\.$/, '') + '; kubectl ' + v('kubectl', ['version', '--client']).replace('Client Version: ', '') + ', Helm ' + v('helm', ['version', '--short']) +
          (tools.includes('docker') ? ', ' + v('docker', ['--version']).replace(/, build.*/, '') + ' (client only, no engine)' : '') + (skipped ? '. ' + skipped : '');
      });
    } else {
      report(name, 'NOT RUN', 'kubectl or helm is not on the PATH');
    }
  }

  // ---- the data inside the quiz page (no browser needed)
  const html = fs.readFileSync(QUIZ, 'utf8');
  const data = JSON.parse(/<script id="quiz-data" type="application\/json">([\s\S]*?)<\/script>/.exec(html)[1]);
  const scriptNames = new Set(fs.readFileSync(path.join(ROOT, 'lib', 'common', 'script-map.tsv'), 'utf8').split('\n').filter(Boolean).map((l) => l.split('\t')[0]));
  await check('Every question has a hint and a fix with commands typed by hand, never a toolkit script', async () => {
    let commands = 0;
    for (const q of data.questions) {
      for (const kind of ['look', 'fix']) {
        must(q[kind].some((s) => s.c), q.id + ': "' + kind + '" shows no command');
        for (const s of q[kind]) {
          for (const text of [s.c, s.p].filter(Boolean)) {
            commands += 1;
            const first = text.split('\n').find((l) => l.trim() && !l.trim().startsWith('#')).trim().replace(/^[A-Z_]+=\S+\s+/, '');
            must(TOOLS.test(first), q.id + ': does not start with a command-line tool: ' + first.slice(0, 60));
            must(!/scripts\//.test(text), q.id + ': names a path under scripts/');
            for (const word of text.split(/[\s|;&]+/)) {
              const base = word.replace(/^.*\//, '').replace(/\.(sh|ps1|bat)$/, '');
              must(!scriptNames.has(base), q.id + ': names the toolkit script ' + word);
            }
          }
        }
      }
    }
    return data.questions.length + ' questions in ' + data.areas.length + ' areas, ' + commands + ' command blocks';
  });
  await check('Image commands come in a Docker and a Podman version', async () => {
    let pairs = 0;
    for (const q of data.questions) {
      for (const s of q.look.concat(q.fix)) {
        if (s.c && /(^|\n|\| *)docker\b/.test(s.c)) { must(s.p && /podman/.test(s.p) && !/(^|\n)docker\b/.test(s.p), q.id + ': a docker step without a Podman version'); pairs += 1; }
      }
    }
    must(pairs >= 10, 'only ' + pairs + ' steps with both versions');
    return pairs + ' steps of the questions';
  });

  // ---- the browser
  let playwright = null;
  try { playwright = require('playwright'); } catch (e) { /* reported below */ }
  if (!playwright) {
    report('Browser checks of the quiz and the tutorial', 'NOT RUN', 'the Node.js package "playwright" is not installed');
    return finish();
  }
  let browser;
  try { browser = await playwright.chromium.launch({ args: ['--no-sandbox'] }); }
  catch (e) {
    report('Browser checks of the quiz and the tutorial', 'NOT RUN', 'Chromium could not be started: ' + String(e.message).split('\n')[0].slice(0, 120));
    return finish();
  }
  const version = browser.version();
  const downloads = fs.mkdtempSync(path.join(os.tmpdir(), 'tk-learn-'));
  const total = data.questions.length;
  const shortTotal = data.areas.reduce((n, a) => n + Math.min(data.perAreaShort, a.n), 0);
  const need = Math.ceil(data.pass * shortTotal / 100);

  try {
    // 1. loading
    let context = await browser.newContext({ viewport: { width: 1280, height: 900 }, acceptDownloads: true });
    let page = await openQuiz(context);
    await check('Quiz: loads without a network request and without a script error', async () => {
      must(page.outside.length === 0, 'requests to: ' + page.outside.join(', '));
      must(page.problems.length === 0, page.problems.join(' / '));
      must(!/https?:\/\/[^"' ]+\.(css|js|woff2?)/.test(html) && !/cdn\./.test(html), 'the page refers to a file on the network');
      return 'Chromium ' + version + ', ' + Math.round(html.length / 1024) + ' KB in one file';
    });
    await check('Quiz: the start page lists every area and an empty report card', async () => {
      const n = await page.locator('table tbody tr').count();
      must(n === data.areas.length, n + ' rows, expected ' + data.areas.length);
      must((await page.locator('table tbody tr >> text=Not tried yet').count()) === n, 'the report card is not empty');
      must(await page.locator('text=' + data.pass + '% or more right').count(), 'the pass mark is not named');
      return n + ' areas, pass mark ' + data.pass + '%';
    });
    await shot(page, '01-quiz-start', true);

    // 2. a hint
    await startRound(page, 'short', 'Dana Example');
    await check('Quiz: the hint shows the commands to look with, and on a second request the steps that fix it', async () => {
      must((await page.locator('#hint-h').count()) === 0, 'the hint is open before it was asked for');
      await page.click('[data-act="hint"]');
      const hint = page.locator('section[aria-labelledby="hint-h"]');
      const look = await hint.locator('pre').count();
      const cmd = (await hint.locator('pre').first().innerText()).trim();
      must(TOOLS.test(cmd.split('\n').find((l) => l.trim() && !l.trim().startsWith('#')).trim()), 'not a command: ' + cmd.slice(0, 60));
      must((await page.locator('#hint-fix-h').count()) === 0, 'the fix is shown before it was asked for');
      let s = await stored(page);
      const id = s.current.ids[0];
      must(s.current.hints[id] === 1, 'the opened hint was not counted');
      await page.click('[data-act="hint-fix"]');
      await page.waitForSelector('#hint-fix-h');
      const all = await hint.locator('pre').count();
      must(all > look, 'no commands for the fix');
      s = await stored(page);
      must(s.current.hints[id] === 2 && Object.keys(s.current.hints).length === 1, 'the second step was not counted');
      must((await page.locator('[data-act="answer"]:not([disabled])').count()) === 4, 'the question can no longer be answered');
      return look + ' command block(s) to look, ' + (all - look) + ' to fix; first: ' + cmd.split('\n')[0].slice(0, 50);
    });
    await shot(page, '02-quiz-question-hint', true);

    // 3. the score survives a reload, in the middle of a round
    await check('Quiz: an unfinished round and its answers survive a reload (local storage)', async () => {
      await page.click('[data-act="answer"][data-index="0"]');
      await page.waitForSelector('#feedback');
      await page.click('[data-act="next"]');
      await page.waitForSelector('[data-act="answer"]:not([disabled])');
      await page.click('[data-act="answer"][data-index="1"]');
      await page.waitForSelector('#feedback');
      const before = await stored(page);
      await page.reload();
      await page.waitForSelector('[data-act="resume"]');
      const after = await stored(page);
      must(JSON.stringify(before.current) === JSON.stringify(after.current), 'the round changed during the reload');
      must(await page.locator('text=2 of ' + shortTotal + ' questions answered, 1 right so far').count(), 'the start page does not show the round in progress');
      must((await page.inputValue('#name')) === 'Dana Example', 'the name was not kept');
      await page.click('[data-act="resume"]');
      await page.waitForSelector('#feedback');
      must(await page.locator('text=question 2 of ' + shortTotal).count(), 'the round did not continue at question 2');
      return 'continued at question 2 of ' + shortTotal;
    });
    await shot(page, '03-quiz-answered', true);
    await page.close();
    await context.close();

    // 4. one answer below the pass mark
    context = await browser.newContext({ viewport: { width: 1280, height: 900 }, acceptDownloads: true });
    page = await openQuiz(context);
    await check('Quiz: one right answer below ' + data.pass + '% gives no certificate', async () => {
      await startRound(page, 'short', 'Dana Example');
      const n = await playRound(page, need - 1);
      must(n === shortTotal, 'the short exam had ' + n + ' questions, expected ' + shortTotal);
      must(await page.locator('h1:has-text("' + (need - 1) + ' of ' + shortTotal + ' right")').count(), 'wrong headline');
      must(await page.locator('text=Not yet').count(), 'the page does not say that the mark was missed');
      must((await page.locator('[data-act="certificate"]').count()) === 0, 'a certificate is offered below the pass mark');
      const s = await stored(page);
      must(s.certificate === null && s.last.passed === false && s.best.right === need - 1, 'stored result is wrong: ' + JSON.stringify(s.last));
      return (need - 1) + ' of ' + shortTotal + ' = ' + s.last.percent + '%';
    });
    await shot(page, '04-quiz-result-failed', true);
    await check('Quiz: the result lists the wrong answers with the right answer, the reason and the fix', async () => {
      const items = page.locator('details');
      must((await items.count()) === shortTotal - (need - 1), (await items.count()) + ' items to look at again');
      await items.first().locator('summary').click();
      must(await items.first().locator('text=Right answer').count(), 'no right answer shown');
      must(await items.first().locator('pre').count() >= 2, 'no commands shown');
      return (shortTotal - need + 1) + ' wrong answers, each with look and fix';
    });

    // 5. exactly the pass mark
    await check('Quiz: exactly ' + data.pass + '% gives the certificate', async () => {
      await page.click('[data-act="home"]');
      await startRound(page, 'short');
      await playRound(page, need);
      must(await page.locator('h1:has-text("' + need + ' of ' + shortTotal + ' right")').count(), 'wrong headline');
      must(await page.locator('text=You passed').count(), 'the page does not say "You passed"');
      must((await page.locator('[data-act="certificate"]').count()) === 1, 'no certificate is offered');
      const s = await stored(page);
      must(s.certificate && s.certificate.right === need && s.certificate.percent === Math.floor(need * 100 / shortTotal), 'stored certificate is wrong');
      must(s.rounds === 2 && s.best.right === need, 'rounds or best result are wrong');
      return need + ' of ' + shortTotal + ' = ' + s.certificate.percent + '%';
    });
    await shot(page, '05-quiz-result-passed', true);

    // 6. the certificate
    await page.click('[data-act="certificate"]');
    await page.waitForSelector('#cert-sheet');
    await check('Certificate: shows the name, the score and the date; no name, no print', async () => {
      must((await page.innerText('#cert-show-name')) === 'Dana Example', 'the name is not on the certificate');
      must(await page.locator('#cert-sheet >> text=' + need + ' of ' + shortTotal + ' questions right').count(), 'the score is not on the certificate');
      must(await page.locator('#cert-sheet >> text=not an official certification').count(), 'the note about self-study is missing');
      await page.fill('#cert-name', '');
      must(await page.isDisabled('[data-act="print"]') && await page.isDisabled('[data-act="download"]'), 'buttons work without a name');
      await page.fill('#cert-name', 'Dana Example');
      must(!(await page.isDisabled('[data-act="print"]')), 'the print button stays off');
      return 'name, ' + need + ' of ' + shortTotal + ', date, number';
    });
    await shot(page, '06-quiz-certificate', true);
    await check('Certificate: Print opens the print dialog, and the print is one landscape page', async () => {
      await page.click('[data-act="print"]');
      must((await page.evaluate(() => window.__printed)) === 1, 'window.print() was not called');
      const pdf = path.join(downloads, 'certificate.pdf');
      await page.pdf({ path: pdf, preferCSSPageSize: true, printBackground: true });
      const raw = fs.readFileSync(pdf, 'latin1');
      const pages = (raw.match(/\/Type\s*\/Page[^s]/g) || []).length;
      must(pages === 1, 'the print has ' + pages + ' pages');
      const box = /\/MediaBox\s*\[\s*0\s+0\s+([\d.]+)\s+([\d.]+)/.exec(raw);
      must(box && parseFloat(box[1]) > parseFloat(box[2]), 'the page is not landscape');
      if (shots) { fs.copyFileSync(pdf, path.join(shots, '07-certificate-print.pdf')); }
      return '1 page, ' + Math.round(box[1]) + ' x ' + Math.round(box[2]) + ' points';
    });
    await check('Certificate: Download saves a PNG picture with the name in the file name', async () => {
      const [download] = await Promise.all([page.waitForEvent('download'), page.click('[data-act="download"]')]);
      const name = download.suggestedFilename();
      must(name === 'Kubernetes-by-hand-certificate-Dana-Example.png', 'file name: ' + name);
      const file = path.join(downloads, name);
      await download.saveAs(file);
      const size = pngSize(file);
      must(size.width === 2200 && size.height === 1556 && size.bytes > 20000, JSON.stringify(size));
      if (shots) { fs.copyFileSync(file, path.join(shots, '08-certificate-download.png')); }
      const shown = await page.locator('#cert-picture img').evaluate((img) => [img.src.slice(0, 22), img.naturalWidth]);
      must(shown[0] === 'data:image/png;base64,' && shown[1] === 2200, 'the picture is not also shown on the page, for saving by hand');
      return name + ', ' + size.width + ' x ' + size.height + ' pixels; also shown on the page for saving by hand';
    });

    // 7. everything is still there after a reload
    await check('Quiz: score, report card and certificate survive a reload', async () => {
      const before = await stored(page);
      await page.reload();
      await page.waitForSelector('form[data-form="setup"]');
      const after = await stored(page);
      must(JSON.stringify(before) === JSON.stringify(after), 'the stored score changed');
      must(await page.locator('text=Best exam').count(), 'no best exam on the start page');
      must((await page.locator('[data-act="certificate"]').count()) === 1, 'the certificate is gone');
      must((await page.locator('table tbody tr >> text=Not tried yet').count()) === 0, 'the report card is empty');
      return 'best exam ' + after.best.right + ' of ' + after.best.total + ', ' + after.rounds + ' rounds';
    });
    await shot(page, '09-quiz-report-card', true);

    // 8. the full exam
    await check('Quiz: the full exam asks every question once, and the options are shuffled', async () => {
      await startRound(page, 'full');
      const s = await stored(page);
      must(s.current.ids.length === total && new Set(s.current.ids).size === total, s.current.ids.length + ' questions');
      const firstIsRight = s.current.ids.filter((id) => s.current.opts[id][0] === 0).length;
      must(firstIsRight > total * 0.1 && firstIsRight < total * 0.45, 'the right answer is first in ' + firstIsRight + ' of ' + total);
      return total + ' questions; the right answer is listed first in ' + firstIsRight;
    });

    // 9. keyboard
    await check('Quiz: H opens the hint (twice: the fix as well), A to D answer', async () => {
      await page.keyboard.press('h');
      await page.waitForSelector('#hint-h');
      must((await page.locator('#hint-fix-h').count()) === 0, 'one key press opened both steps');
      await page.keyboard.press('h');
      await page.waitForSelector('#hint-fix-h');
      await page.keyboard.press('b');
      await page.waitForSelector('#feedback');
      const s = await stored(page);
      const id = s.current.ids[0];
      must(s.current.answers[id] === s.current.opts[id][1], 'B did not choose the second option');
      return 'hint and answer by keyboard';
    });
    await page.click('[data-act="home"]');

    // 10. practice gives no certificate
    await page.close();
    await context.close();
    context = await browser.newContext({ viewport: { width: 1280, height: 900 } });
    page = await openQuiz(context, '#practice=images');
    await check('Quiz: a link from the tutorial sets up practice for one area', async () => {
      must(await page.isChecked('input[name="mode"][value="practice"]'), 'practice is not selected');
      const ticked = await page.locator('input[data-act="pick"]:checked').evaluateAll((els) => els.map((e) => e.value));
      must(ticked.length === 1 && ticked[0] === 'images', 'ticked: ' + ticked.join(','));
      return 'quiz.html#practice=images';
    });
    await check('Quiz: practice does not count for the certificate, even with every answer right', async () => {
      await page.fill('#name', 'Dana Example');
      await page.click('form[data-form="setup"] button[type="submit"]');
      const n = await playRound(page, 999);
      const s = await stored(page);
      must(s.last.right === n && s.last.percent === 100 && s.last.exam === false, JSON.stringify(s.last));
      must(s.certificate === null && s.best === null, 'practice produced a certificate or a best exam');
      must((await page.locator('[data-act="certificate"]').count()) === 0, 'a certificate is offered after practice');
      must(await page.locator('text=No mistakes').count(), 'the page does not say that nothing was wrong');
      return n + ' of ' + n + ' right, no certificate';
    });

    // 11. Docker / Podman
    await check('Quiz: the Docker/Podman switch changes the commands and is remembered', async () => {
      await page.click('[data-act="home"]');
      await page.check('input[name="mode"][value="practice"]');
      await page.check('input[data-act="pick"][value="images"]');
      const ticked = await page.locator('input[data-act="pick"]:checked').count();
      must(ticked === 1, ticked + ' areas are ticked, expected only "images"');
      await page.click('form[data-form="setup"] button[type="submit"]');
      let seen = null;
      for (let i = 0; i < 12 && !seen; i++) {
        await page.waitForSelector('[data-act="answer"]:not([disabled])');
        await page.click('[data-act="answer"][data-index="0"]');
        await page.waitForSelector('#feedback');
        if (await page.locator('#feedback [data-act="tool"]').count()) {
          const labels = (await page.locator('#feedback [data-label]').allInnerTexts()).filter((t) => /^With /.test(t));
          must(labels.length > 0 && labels.every((t) => t === 'With Docker'), 'labels before the switch: ' + labels.join(', '));
          const docker = await page.locator('#feedback pre').allInnerTexts();
          await page.click('#feedback [data-act="tool"][data-tool="podman"]');
          await page.waitForSelector('#feedback [data-label]:text-is("With Podman")');
          const podman = await page.locator('#feedback pre').allInnerTexts();
          must(docker.join('\n') !== podman.join('\n') && /podman/.test(podman.join('\n')), 'the commands did not change');
          seen = podman.find((t) => /podman/.test(t)).split('\n')[0];
        } else if (await page.$('[data-act="next"]')) { await page.click('[data-act="next"]'); } else { break; }
      }
      must(seen, 'no question with a Docker and a Podman version was found');
      must((await stored(page)).tool === 'podman', 'the choice was not stored');
      await page.reload();
      await page.waitForSelector('form[data-form="setup"]');
      must((await page.getAttribute('body', 'data-tool')) === 'podman', 'the choice was lost in the reload');
      return seen.slice(0, 70);
    });
    await shot(page, '10-quiz-start-with-round', true);

    // 12. wipe
    await check('Quiz: "Wipe my score" asks first and then removes everything from the browser', async () => {
      await page.click('[data-act="wipe"]');
      must((await stored(page)) !== null, 'the score was wiped without a question');
      await page.click('[data-act="wipe-no"]');
      must((await stored(page)).rounds >= 1, 'the score is gone although "Keep it" was chosen');
      await page.click('[data-act="wipe"]');
      await page.click('[data-act="wipe-yes"]');
      must((await page.evaluate((k) => window.localStorage.getItem(k), KEY)) === null, 'the key is still in local storage');
      must((await page.locator('table tbody tr >> text=Not tried yet').count()) === data.areas.length, 'the report card is not empty');
      return 'key ' + KEY + ' removed';
    });
    await page.close();
    await context.close();

    // 13. a browser that gives no storage
    context = await browser.newContext({ viewport: { width: 1280, height: 900 } });
    await context.addInitScript(() => {
      Object.defineProperty(window, 'localStorage', { get() { throw new DOMException('denied', 'SecurityError'); } });
    });
    page = await openQuiz(context, '#practice=helm');
    await check('Quiz: works when the browser refuses local storage, and says that the score is not kept', async () => {
      must(await page.locator('text=does not keep data').count(), 'no note about the missing storage');
      await page.click('form[data-form="setup"] button[type="submit"]');
      const n = await playRound(page, 2);
      must(await page.locator('h1:has-text("2 of ' + n + ' right")').count(), 'the round did not finish');
      must(page.problems.length === 0, page.problems.join(' / '));
      return 'a round of ' + n + ' questions finished in memory';
    });
    await page.close();
    await context.close();

    // 14. a phone
    context = await browser.newContext({ viewport: { width: 360, height: 740 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
    page = await openQuiz(context);
    await check('Quiz: fits a phone screen 360 pixels wide (start page, question, result, certificate)', async () => {
      const wide = async (what) => {
        const w = await page.evaluate(() => [document.documentElement.scrollWidth, document.documentElement.clientWidth]);
        must(w[0] <= w[1] + 1, what + ' is ' + w[0] + ' pixels wide in a window of ' + w[1]);
      };
      await wide('the start page');
      await shot(page, '11-phone-start', true);
      await startRound(page, 'short', 'Dana Example');
      await page.tap('[data-act="hint"]');
      await wide('a question with its hint');
      await shot(page, '12-phone-question', true);
      await playRound(page, 999);
      await wide('the result');
      await page.tap('[data-act="certificate"]');
      await page.waitForSelector('#cert-sheet');
      await wide('the certificate');
      await shot(page, '13-phone-certificate', true);
      return 'no sideways scrolling';
    });
    await page.close();
    await context.close();

    // ---- the tutorial
    const thtml = fs.readFileSync(TUTORIAL, 'utf8');
    context = await browser.newContext({ viewport: { width: 1280, height: 900 } });
    await context.grantPermissions(['clipboard-read', 'clipboard-write']).catch(() => {});
    page = await context.newPage();
    const outside = [];
    const problems = [];
    page.on('request', (r) => { if (!/^(file|data|blob):/.test(r.url())) { outside.push(r.url()); } });
    page.on('pageerror', (e) => problems.push(String(e)));
    await page.goto(pathToFileURL(TUTORIAL).href);
    await check('Tutorial: loads without a network request and without a script error', async () => {
      must(outside.length === 0, 'requests to: ' + outside.join(', '));
      must(problems.length === 0, problems.join(' / '));
      return Math.round(thtml.length / 1024) + ' KB in one file';
    });
    await check('Tutorial: has a chapter for every area and a card for every question of the quiz', async () => {
      const ids = new Set(await page.evaluate(() => Array.from(document.querySelectorAll('[id]')).map((e) => e.id)));
      for (const a of data.areas) { must(ids.has(a.id), 'no chapter with the id ' + a.id); }
      for (const q of data.questions) { must(ids.has(q.id), 'no card with the id ' + q.id); }
      const steps = await page.locator('section[id^="step-"]').count();
      must(steps >= 10, 'the worked example has only ' + steps + ' steps');
      return data.areas.length + ' chapters, ' + data.questions.length + ' cards, ' + steps + ' steps in the worked example';
    });
    await check('Tutorial: every link inside the page, to the quiz and to the script folders leads somewhere', async () => {
      const links = await page.evaluate(() => Array.from(document.querySelectorAll('a[href]')).map((a) => a.getAttribute('href')));
      const ids = new Set(await page.evaluate(() => Array.from(document.querySelectorAll('[id]')).map((e) => e.id)));
      const areaIds = new Set(data.areas.map((a) => a.id));
      let inside = 0; let toQuiz = 0; let toFiles = 0;
      for (const href of links) {
        if (href.startsWith('#')) { must(ids.has(href.slice(1)), 'no target for ' + href); inside += 1; }
        else if (href.startsWith('quiz.html')) {
          const m = /^quiz\.html(?:#practice=(.+))?$/.exec(href);
          must(m && (!m[1] || areaIds.has(m[1])), 'bad link to the quiz: ' + href);
          toQuiz += 1;
        } else {
          must(!/^[a-z]+:/.test(href), 'a link leaves the project: ' + href);
          must(fs.existsSync(path.join(ROOT, 'learn', href)), 'missing file: ' + href);
          toFiles += 1;
        }
      }
      return inside + ' inside the page, ' + toQuiz + ' to the quiz, ' + toFiles + ' to files of the toolkit';
    });
    await check('Tutorial: the Docker/Podman switch shows one version of each image command', async () => {
      const count = async () => page.evaluate(() => {
        const visible = (e) => e.getClientRects().length > 0;
        const labels = Array.from(document.querySelectorAll('[data-label]')).filter((p) => /^With (Docker|Podman)$/.test(p.textContent));
        return { docker: labels.filter((p) => p.textContent === 'With Docker' && visible(p)).length, podman: labels.filter((p) => p.textContent === 'With Podman' && visible(p)).length, all: labels.length };
      });
      const a = await count();
      must(a.docker > 20 && a.podman === 0 && a.all === a.docker * 2, 'with Docker chosen: ' + JSON.stringify(a));
      await page.click('[data-tool-pick="podman"]');
      const b = await count();
      must(b.podman === a.docker && b.docker === 0, 'with Podman chosen: ' + JSON.stringify(b));
      await page.reload();
      const c = await count();
      must(c.podman === a.docker && c.docker === 0, 'the choice was lost in a reload');
      return a.docker + ' command blocks have both versions';
    });
    await shot(page, '14-tutorial-top', false);
    await check('Tutorial: Copy puts the command on the clipboard', async () => {
      const block = page.locator('#step-1 [data-copy]:visible').first();
      await block.scrollIntoViewIfNeeded();
      const text = await block.locator('xpath=ancestor::div[contains(@class, "chalkboard")]').locator('pre').innerText();
      await block.click();
      await page.waitForFunction(() => Array.from(document.querySelectorAll('#step-1 [data-copy]')).some((b) => /Copied|Select and copy/.test(b.textContent)));
      const label = await block.innerText();
      let clip = null;
      try { clip = await page.evaluate(() => navigator.clipboard.readText()); } catch (e) { /* no clipboard in this browser */ }
      must(label === 'Copied', 'the button says: ' + label);
      if (clip !== null) { must(clip.trim() === text.trim(), 'the clipboard holds something else'); }
      return clip !== null ? 'clipboard holds the ' + text.trim().split('\n').length + ' lines of the block' : 'the button reports Copied (clipboard not readable here)';
    });
    await page.locator('#pods').scrollIntoViewIfNeeded();
    await shot(page, '15-tutorial-chapter', false);
    await page.locator('#pods-crashloop').scrollIntoViewIfNeeded();
    await shot(page, '16-tutorial-card', false);
    await page.close();
    await context.close();

    context = await browser.newContext({ viewport: { width: 360, height: 740 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
    page = await context.newPage();
    await page.goto(pathToFileURL(TUTORIAL).href);
    await check('Tutorial: fits a phone screen 360 pixels wide', async () => {
      const w = await page.evaluate(() => [document.documentElement.scrollWidth, document.documentElement.clientWidth]);
      must(w[0] <= w[1] + 1, 'the page is ' + w[0] + ' pixels wide in a window of ' + w[1]);
      return 'no sideways scrolling; long commands scroll inside their block';
    });
    await shot(page, '17-phone-tutorial', false);
    await page.locator('#step-3').scrollIntoViewIfNeeded();
    await shot(page, '18-phone-tutorial-step', false);
    await page.close();
    await context.close();
  } finally {
    await browser.close();
    fs.rmSync(downloads, { recursive: true, force: true });
  }
  return finish();
}

function finish() {
  const count = (r) => rows.filter((x) => x[1] === r).length;
  const fail = count('FAIL'); const notRun = count('NOT RUN'); const pass = count('PASS');
  const result = fail ? 'FAIL' : (notRun ? 'INCOMPLETE' : 'PASS');
  console.log('\n' + result + ': ' + rows.length + ' checks, ' + pass + ' passed, ' + fail + ' failed, ' + notRun + ' not run');
  if (record) {
    const dir = path.join(ROOT, 'tests', 'results', 'suites');
    fs.mkdirSync(dir, { recursive: true });
    fs.writeFileSync(path.join(dir, 'learn.tsv'), rows.map((r) => ['learn'].concat(r).join('\t').replace(/\n/g, ' ')).join('\n') + '\n');
    fs.writeFileSync(path.join(dir, 'learn.status'), [result, rows.length, pass, 0, fail, notRun, 0, new Date().toISOString().replace(/\.\d+Z$/, 'Z')].join('\t') + '\n');
    console.log('Recorded in tests/results/suites/learn.tsv');
  }
  process.exit(fail ? 1 : 0);
}

main().catch((e) => { console.error(e); process.exit(1); });
