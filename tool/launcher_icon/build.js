// Draws the five launcher icons into android/app/src/main/res. Run from the repository root:
//   node tool/launcher_icon/build.js      (needs Playwright with Chromium)
const fs = require('fs');
const { chromium } = require('playwright');
const { stages, fg, bg } = require('./stages.js');
const RES = 'android/app/src/main/res';
const DENSITY = { mdpi: 1, hdpi: 1.5, xhdpi: 2, xxhdpi: 3, xxxhdpi: 4 };
(async () => {
  const font = fs.readFileSync('assets/fonts/Inter-700.ttf').toString('base64');
  const browser = await chromium.launch();
  const page = await browser.newPage();
  const shot = async (svg, size, path) => {
    await page.setViewportSize({ width: size, height: size });
    await page.setContent(`<style>@font-face{font-family:Inter;font-weight:700;src:url(data:font/ttf;base64,${font})}body{margin:0}svg{display:block;width:${size}px;height:${size}px}</style>${svg}`);
    await page.evaluate(() => document.fonts.load('700 10px Inter').then(() => document.fonts.ready));
    await page.screenshot({ path, omitBackground: true });
  };
  for (const [i, s] of stages.entries()) {
    const name = i ? `ic_launcher_stage${i}` : 'ic_launcher';
    for (const [d, k] of Object.entries(DENSITY)) {
      // Adaptive layer: 108dp, of which launchers show the middle 72dp (388 drawing units).
      await shot(`<svg viewBox="-35 -35 582 582">${fg(s)}</svg>`, 108 * k, `${RES}/drawable-${d}/${name}_foreground.png`);
      await shot(`<svg viewBox="62 62 388 388" style="border-radius:22%">${bg(s, i)}${fg(s)}</svg>`, 48 * k, `${RES}/mipmap-${d}/${name}.png`);
    }
    fs.writeFileSync(`${RES}/drawable/${name}_background.xml`, `<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
    <gradient android:angle="315" android:startColor="${s.a}" android:endColor="${s.b}" />
</shape>
`);
    fs.writeFileSync(`${RES}/mipmap-anydpi-v26/${name}.xml`, `<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/${name}_background" />
    <foreground android:drawable="@drawable/${name}_foreground" />
</adaptive-icon>
`);
  }
  await browser.close();
})();
