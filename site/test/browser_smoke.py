"""Run against the local site with Python Playwright installed."""
import os
from pathlib import Path

from playwright.sync_api import sync_playwright, expect


def main():
    base = os.environ.get('BOOKTOK_SITE_URL', 'http://127.0.0.1:5173')
    output = os.environ.get('BOOKTOK_SCREENSHOT_DIR')
    checks = 0
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(headless=True)
        for width in [390, 1440]:
            page = browser.new_page(viewport={'width': width, 'height': 900})
            errors = []
            page.on('pageerror', lambda error: errors.append(str(error)))
            page.goto(base, wait_until='networkidle')
            expect(page.get_by_role('heading', name='Android release in preparation')).to_be_visible()
            checks += 1
            assert page.locator('a[href*="/releases"]').count() == 0
            checks += 1
            assert page.locator('#card-styles button').all_text_contents() == ['Noir', 'Paper', 'Cover']
            checks += 1
            tuner = page.get_by_role('slider', name='Choose a listening band')
            tuner.focus()
            tuner.press('ArrowRight')
            tuner.press('ArrowRight')
            expect(tuner).to_have_attribute('aria-valuetext', 'Podcasts')
            checks += 1
            expect(tuner).to_have_attribute('aria-valuemax', '3')
            checks += 1
            expect(page.locator('#band-title')).to_have_text('Podcasts')
            checks += 1
            assert page.evaluate('document.documentElement.scrollWidth <= innerWidth')
            checks += 1
            page.locator('#card-styles button').filter(has_text='Paper').click()
            expect(page.locator('#card-styles button[aria-pressed="true"]')).to_have_text('Paper')
            checks += 1
            assert not errors, errors
            checks += 1
            if output:
                Path(output).mkdir(parents=True, exist_ok=True)
                page.screenshot(path=str(Path(output) / f'site-{width}-quote.png'))
                page.get_by_role('heading', name='Android release in preparation').scroll_into_view_if_needed()
                page.screenshot(path=str(Path(output) / f'site-{width}-release.png'))
            page.close()
        browser.close()
    print(f'Browser assertions: {checks} passed; 0 page errors; widths 390 and 1440')


if __name__ == '__main__':
    main()
