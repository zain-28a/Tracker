// The app's own Dart code, compiled by build.sh from engine/bridge.dart. Loaded when a
// scene that needs it is near, once.

let loading = null;

/** Resolves to `{ parse(line, now), score(goal, total), report(minutes, language) }`. */
export function loadEngine() {
  loading ??= new Promise((resolve, reject) => {
    const script = document.createElement('script');
    script.src = new URL('../../assets/engine.js', import.meta.url).href;
    script.onerror = () => { loading = null; reject(new Error('The engine did not load')); };
    script.onload = () => {
      const { parse, score, report } = globalThis.disciline;
      resolve({
        /** What a quick line means at `now`, a local ISO time such as '2026-12-28T16:10:00'. */
        parse: (line, now) => JSON.parse(parse(line, now)),
        /** 0 to 1. `goal`: { type: 'atLeast' | 'atMost' | 'between', lower, upper }. */
        score: ({ type, lower = 0, upper = 0 }, total) => score(type, lower, upper, total),
        /** The report of a made-up week: seven days of minutes studied, 'en' or 'ar'. */
        report: (minutes, language) => JSON.parse(report(JSON.stringify(minutes), language)),
      });
    };
    document.head.append(script);
  });
  return loading;
}
