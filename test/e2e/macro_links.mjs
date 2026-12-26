// On an old version of a page the macros link to the current version of other pages.
import { e2e } from '../../.codex/e2e/lib.mjs';

const t = await e2e('macro_links');
const wiki = '/projects/e2e-project/wiki';
const old = `${wiki}/Old_links/3`;

const openOld = async () => {
  await t.go(`${wiki}/Old_links`);
  await t.page.locator('#content .contextual .drdn-trigger').first().click();
  await t.page.click('#content a[href$="/Old_links/history"]');
  await t.settle();
  await t.page.locator(`#content a[href$="${old}"]`).first().click();
  await t.settle();
};

await t.login('manager');
await openOld();
t.check('old version');
await t.shot('old-version', 'Version 3 of a page, with the lists of the macros');

const lists = {
  recent: '.wiki_extensions_recent a:text-is("Tagged one")',
  popularity: '.wikiext-popularity a:text-is("Tagged one")',
  taggedpages: '.wikiext-taggedpages a:text-is("Tagged one")',
  wiki: '.wiki-page a:text-is("wiki link")',
};
for (const [macro, link] of Object.entries(lists)) {
  await openOld();
  const href = await t.page.locator(link).getAttribute('href', { timeout: 5000 });
  if (/\/\d+$/.test(href)) t.problems.push(`${macro}: link to a version: ${href}`);
  await t.page.locator(link).click();
  await t.settle();
  t.check(macro);
}
await t.shot('linked-page', 'A page with one version, opened from the macro on version 3 of the other page');

await openOld();
await t.page.getByText('New page', { exact: true }).click();
const title = t.page.locator('input[id^="new_page_title_"]');
await title.waitFor({ state: 'visible' });
await title.fill('Made from an old version');
await t.page.waitForTimeout(800);
await t.page.getByText('Create', { exact: true }).click();
await t.page.waitForURL(/\/wiki\/Made/);
await t.settle();
t.check('new_page');
if (!(await t.page.locator('#content_text').count())) t.problems.push(`new_page: no edit form on ${t.page.url()}`);
await t.shot('new-page', 'new_page on version 3 leads to the edit form of the new page');

await t.done();
