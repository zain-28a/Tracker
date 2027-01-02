// The presentation speaks English or Arabic. The choice is read once, before any scene is
// built, and changing it loads the page again on the same scene.

const KEY = 'disciline-lang';
const asked = new URLSearchParams(location.search).get('lang');
let kept = null;
try { kept = localStorage.getItem(KEY); } catch { /* no storage */ }

export const AR = (asked ?? kept) === 'ar';
export const LANG = AR ? 'ar' : 'en';
/** For `toLocaleString`: Arabic keeps Western digits, as in the app. */
export const LOCALE = AR ? 'ar-u-nu-latn' : 'en-US';
export const tr = (en, ar) => (AR ? ar : en);
/** A picture of the app in this language. */
export const screen = (name) => `assets/screens/${name}${AR ? '-ar' : ''}.webp`;

export function switchLanguage() {
  const next = AR ? 'en' : 'ar';
  try { localStorage.setItem(KEY, next); } catch { /* the address carries it */ }
  const url = new URL(location.href);
  url.searchParams.set('lang', next);
  location.replace(url);
}

document.documentElement.lang = LANG;
