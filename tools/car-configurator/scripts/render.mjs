// Automated renders and export through the configurator (headless Chrome).
// Usage: npm run render -- [parameters.json] [output-folder]
// Requires: npm run build, and Google Chrome or Chromium installed
// (path configurable with the CHROME environment variable).
import { chromium } from 'playwright-core'
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs'
import { resolve } from 'node:path'
import { pathToFileURL } from 'node:url'

const [input, output = 'renders'] = process.argv.slice(2)
mkdirSync(output, { recursive: true })
const browser = await chromium.launch({
  executablePath: process.env.CHROME || '/usr/bin/google-chrome',
  args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
})
const page = await browser.newPage({ viewport: { width: 1500, height: 900 }, colorScheme: 'light' })
page.on('pageerror', (e) => console.error('Page error:', e.message))
await page.goto(pathToFileURL(resolve('dist/index.html')).href)
await page.waitForFunction(() => window.gp)
if (input) await page.evaluate((p) => window.gp.setParams(p), JSON.parse(readFileSync(input, 'utf8')))
const wait = (ms) => page.waitForTimeout(ms)
for (const v of ['three-quarter', 'rear', 'side', 'top', 'front']) {
  await page.evaluate((x) => window.gp.view(x), v)
  await wait(1200)
  await page.screenshot({ path: `${output}/${v}.png` })
}
await page.evaluate(() => { window.gp.view('three-quarter'); window.gp.explode(true) })
await wait(1800)
await page.screenshot({ path: `${output}/exploded.png` })
const b64 = await page.evaluate(() => window.gp.exportGlbBase64())
writeFileSync(`${output}/single-seater.glb`, Buffer.from(b64, 'base64'))
console.log('Renders and .glb in', output)
await browser.close()
