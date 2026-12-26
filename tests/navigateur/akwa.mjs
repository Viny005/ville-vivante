// Joue l'essai illustré d'Akwa dans un vrai navigateur, ordinateur puis téléphone.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {mkdirSync} from 'node:fs';
import {createRequire} from 'node:module';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';

const {chromium} = createRequire(import.meta.url)('playwright');
const sortie = resolve(process.argv[2] || 'resultat-navigateur');
mkdirSync(sortie, {recursive: true});
const page_html = resolve(sortie, 'Akwa.html');
execFileSync(process.execPath, ['prototypes/akwa/preview/assembler.mjs', page_html]);

const navigateur = await chromium.launch();
for (const [nom, options] of [
  ['ordinateur', {viewport: {width: 1280, height: 720}}],
  ['telephone', {viewport: {width: 390, height: 844}, hasTouch: true, isMobile: true}],
]) {
  const contexte = await navigateur.newContext(options);
  const page = await contexte.newPage();
  const erreurs = [];
  page.on('pageerror', e => erreurs.push(String(e)));
  page.on('console', m => m.type() === 'error' && erreurs.push(m.text()));
  await page.goto(pathToFileURL(page_html).href);
  await page.locator('#body .btn').first().waitFor();
  const depart = await page.locator('#body').innerText();
  assert.match(depart, /Décrocher/i, `${nom} : l'appel est proposé`);
  await page.locator('#body .btn', {hasText: /Décrocher/i}).click();
  await page.waitForFunction(avant => document.querySelector('#body').innerText !== avant, depart);
  assert.ok(await page.locator('.pin').count() > 0, `${nom} : les repères de la rue sont là`);
  // Un repère au clavier ou au doigt fait réagir la scène.
  const scene = await page.locator('#body').innerText();
  if (nom === 'ordinateur') await page.keyboard.press('1');
  else await page.locator('.pin').first().tap();
  await page.waitForFunction(avant => document.querySelector('#body').innerText !== avant, scene, {timeout: 5000});
  const debord = await page.evaluate(() => document.documentElement.scrollWidth - innerWidth);
  assert.ok(debord <= 0, `${nom} : la page déborde de ${debord} px`);
  await page.screenshot({path: resolve(sortie, `${nom}.png`)});
  assert.deepEqual(erreurs, [], `${nom} : aucune erreur dans la page`);
  console.log(`OK • ${nom}`);
  await contexte.close();
}
await navigateur.close();
