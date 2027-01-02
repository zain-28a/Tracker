import { LANG, tr } from '../core/lang.js';
import { clamp, lerp } from '../core/motion.js';
import { draggable, arrowSteps, segmentedHtml, segmented } from '../core/parts.js';
import { rgb, COLORS } from '../core/draw.js';

const DAYS = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
const WEEK = [95, 130, 80, 125, 60, 0, 45];
const LIFTED = { day: 5, minutes: 170 }; // what the unseen hand does on entry
const MOST = 240;
const RHYTHM = 750; // the letter is written again at most this often, in ms
const WEEKDAYS = ['الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'];
const DATES = { en: '20 to 26 December', ar: '20 إلى 26 ديسمبر' };
const OVERALL = { en: 'overall', ar: 'في المجمل' };

// What the engine says of WEEK, for when it cannot be loaded.
const KEPT = {
  en: {
    headline: 'Close to complete',
    adherence: 0.8586,
    paragraphs: [
      [
        'The week ended at 86%, and the gaps were small.',
        'Set beside the previous week, almost nothing has shifted overall.',
      ],
      [
        'Nothing was kept better than \u2068Sleep\u2069, at 99%.',
        'The limit on \u2068Phone\u2069 held for 5 of 7 days.',
      ],
      [
        '\u2068Study\u2069 fell short of its goal on 5 of 7 days.',
        'Friday did not go to plan, at 60%.',
        'Tie \u2068Study\u2069 to something you already do every day, right before it or right after.',
      ],
      [
        'One pattern, though not a reason: on days with more \u2068Study\u2069, \u2068Phone\u2069 comes to about 1 hour 48 minutes, and to 2 hours 24 minutes on the rest.',
        'If something here looks off, the entries behind it can still be corrected.',
      ],
    ],
  },
  ar: {
    headline: '«\u2068الدراسة\u2069» دون الهدف',
    adherence: 0.8586,
    paragraphs: [
      [
        'أنجزت معظم ما أردته هذا الأسبوع، بنسبة 86%.',
        'بجانب الأسبوع السابق، يكاد لا يتغير شيء في المجمل.',
        'جاء هدف «\u2068النوم\u2069» أولًا، عند 99%.',
        'وإلى جانب ذلك، ظل متتبع «\u2068الهاتف\u2069» في مكانه، ضمن الحد في 5 أيام من أصل 7.',
      ],
      [
        'أمران يتحركان معًا في الغالب. في الأيام التي أكثرت فيها من «\u2068الدراسة\u2069» يدور المعتاد في «\u2068الهاتف\u2069» حول ساعة و48 دقيقة، وفي غيرها حول ساعتين و24 دقيقة.',
      ],
      [
        'أكثر ما تعثر هو هدف «\u2068الدراسة\u2069»، ولم يكتمل في 5 أيام من أصل 7.',
        'وفوق ذلك، لم يسر يوم الجمعة كما خُطط له، ووقف عند 60%.',
        'حدّد من الآن أول يوم وأول ساعة لـ«\u2068الدراسة\u2069»، واترك الباقي لوقته.',
        'الأسبوع الجديد صفحة بيضاء، وهذه الصفحة محفوظة.',
      ],
    ],
  },
};

const clock = (minutes) => `${Math.floor(minutes / 60)}:${String(minutes % 60).padStart(2, '0')}`;

export default {
  id: 'letter',
  title: tr('The letter', 'الرسالة'),
  html: `
    <div class="week-side">
      <h2 class="title" data-in>${tr('Your week writes you a letter.', 'أسبوعك يكتب لك رسالة.')}</h2>
      <p class="lede" data-in="1">${tr('Every sentence rests on your own records. It never claims a cause.', 'كل جملة تستند إلى سجلّاتك. ولا تدّعي سببًا أبدًا.')}</p>
      <div class="week">
        ${DAYS.map((day, i) => `<div class="day" role="slider" tabindex="0" data-day="${i}" aria-orientation="vertical"
          aria-label="Study on ${day}" aria-valuemin="0" aria-valuemax="${MOST}">
          <span data-in="2">${tr(day.slice(0, 3), WEEKDAYS[i])}<b></b></span></div>`).join('')}
      </div>
      <p class="note hint" data-in="3"><i class="dot"></i>${tr('Study, at least 2 hours a day. Drag any day.', 'الدراسة، ساعتان على الأقل يوميًا. اسحب أي يوم.')}</p>
    </div>
    <article class="letter" data-in="2" aria-label="The letter">
      <header><span class="dates"></span><span class="overall"><b></b> <span></span></span></header>
      <div class="pages"></div>
      <footer>
        ${segmentedHtml('language', tr('Language of the letter', 'لغة الرسالة'), [['en', 'English'], ['ar', 'العربية']], LANG)}
        <p class="note">${tr('The app’s own report code, compiled for this page. The week is made up.', 'كود التقرير من التطبيق نفسه، مُترجمًا لهذه الصفحة. والأسبوع افتراضي.')}</p>
      </footer>
    </article>`,

  mount(ctx) {
    this.pages = ctx.$('.pages');
    this.days = ctx.$$('.day');
    this.minutes = [...WEEK];
    this.language = LANG;
    this.control = segmented(ctx.$('.segmented'), (language) => {
      this.language = language;
      this.hush();
      this.write(ctx);
    });
    ctx.$('[data-value=ar]').lang = 'ar';
    this.days.forEach((element, i) => {
      draggable(element, {
        onStart: () => { this.hush(); this.held = i; },
        onMove: ({ y }) => this.set(ctx, i, (this.bottom - y) / (this.bottom - this.top) * MOST),
        onEnd: () => { this.held = -1; },
      });
      arrowSteps(element, (step) => { this.hush(); this.set(ctx, i, this.minutes[i] + step * 5); });
    });
    this.held = -1;
    this.measure(ctx);
  },

  resize(ctx) {
    if (!this.pages) return;
    this.measure(ctx);
    if (ctx.current) this.show(ctx, { still: true });
  },

  enter(ctx, { forward }) {
    this.held = -1;
    this.minutes = [...WEEK];
    if (!forward) this.minutes[LIFTED.day] = LIFTED.minutes;
    this.measure(ctx);
    this.days.forEach((_, i) => this.set(ctx, i, this.minutes[i], { jump: true }));
    this.language = LANG;
    this.control.set(LANG, { silent: true });
    this.report = null;
    this.write(ctx, { still: true });
    ctx.loadEngine().then((engine) => {
      this.engine = engine;
      if (!ctx.current) return;
      this.write(ctx, { still: true });
      if (forward) this.hand = setTimeout(() => this.set(ctx, LIFTED.day, LIFTED.minutes, { slowly: true }), 2300);
    }, () => ctx.element.classList.add('fixed'));
  },

  leave() { this.hush(); clearTimeout(this.waiting); this.waiting = null; },

  /** The unseen hand lets go as soon as someone else takes over. */
  hush() { clearTimeout(this.hand); },

  /** Where the seven points are, from the columns the style sheet lays out. */
  measure(ctx) {
    const { view } = ctx, week = ctx.$('.week').getBoundingClientRect();
    const column = week.width / DAYS.length;
    this.xs = DAYS.map((_, i) => week.left + column * (i + 0.5));
    this.top = week.top + 14;
    this.bottom = week.bottom - 62;
    // Beside the letter the line fades before it reaches the text.
    this.beside = view.w >= 800 && view.w > view.h;
    this.end = this.beside ? week.right + view.w * 0.03 : view.w + 40;
  },

  y(minutes) { return lerp(this.bottom, this.top, minutes / MOST); },

  set(ctx, day, wanted, { jump = false, slowly = false } = {}) {
    const minutes = clamp(Math.round(wanted / 5) * 5, 0, MOST);
    const spring = ctx.spring(`day${day}`, minutes, {});
    spring.response = slowly ? 1.3 : 0.3;
    if (jump) spring.jump(minutes); else spring.to(minutes);
    const element = this.days[day];
    element.ariaValueNow = minutes;
    element.ariaValueText = tr(`${Math.floor(minutes / 60)} hours ${minutes % 60} minutes`, `${Math.floor(minutes / 60)} ساعة و${minutes % 60} دقيقة`);
    element.querySelector('b').textContent = clock(minutes);
    if (this.minutes[day] === minutes) return;
    this.minutes[day] = minutes;
    if (!jump) this.write(ctx);
  },

  /** Asks the engine now, and puts the answer on paper at a calm rhythm. */
  write(ctx, { still = false } = {}) {
    this.report = this.engine ? this.engine.report(this.minutes, this.language) : KEPT[this.language];
    ctx.spring('overall', this.report.adherence).to(this.report.adherence);
    const wait = still ? 0 : RHYTHM - (performance.now() - (this.writtenAt ?? 0));
    if (wait <= 0) this.show(ctx, { still });
    else this.waiting ??= setTimeout(() => this.show(ctx), wait);
  },

  /** Sentences that say the same in the same place stay; the others are written over the old. */
  show(ctx, { still = false } = {}) {
    clearTimeout(this.waiting);
    this.waiting = null;
    const { report, language, pages } = this;
    if (!report) return;
    const words = JSON.stringify([report.headline, report.paragraphs]);
    if (!still && words === this.words) return;
    this.words = words;
    this.writtenAt = performance.now();
    ctx.$('.letter').dir = language === 'ar' ? 'rtl' : 'ltr';
    ctx.$('.letter').lang = language;
    ctx.$('.dates').textContent = DATES[language];
    ctx.$('.overall span').textContent = OVERALL[language];

    const page = document.createElement('div');
    page.className = 'page';
    const line = (tag, sentences) => {
      const element = document.createElement(tag);
      for (const text of sentences) {
        const span = document.createElement('span');
        span.className = 'sentence';
        // The engine puts names between isolate marks; the app sets them bolder, and so does this.
        for (const part of text.split(/(\u2068[^\u2069]*\u2069|\s+)/)) {
          if (!part.trim()) { span.append(part); continue; }
          const word = document.createElement(part[0] === '\u2068' ? 'b' : 'span');
          word.className = 'word';
          word.textContent = part;
          span.append(word);
        }
        element.append(span, ' ');
      }
      page.append(element);
    };
    line('h3', [report.headline]);
    report.paragraphs.forEach((sentences) => line('p', sentences));

    const old = pages.querySelector('.page:not(.old)');
    pages.append(page);
    // Whole sentences only: what does not fit on a small screen is left out from the end.
    while (page.offsetHeight > pages.clientHeight && page.children.length > 1) {
      const last = page.lastElementChild;
      last.lastElementChild.remove();
      if (!last.childElementCount) last.remove();
    }
    if (still) { pages.replaceChildren(page); return; }

    const place = (span) => {
      const first = span.firstElementChild;
      return `${first.offsetLeft} ${first.offsetTop} ${span.textContent}`;
    };
    const before = new Map([...old?.querySelectorAll('.sentence') ?? []].map((s) => [place(s), s]));
    let turn = 0;
    for (const sentence of page.querySelectorAll('.sentence')) {
      const same = before.get(place(sentence));
      if (same) { same.style.visibility = 'hidden'; continue; }
      for (const word of sentence.children) word.style.animationDelay = `${160 + Math.min(turn++ * 11, 900)}ms`;
      sentence.classList.add('new');
    }
    pages.querySelectorAll('.old').forEach((page) => page.remove());
    if (old) {
      old.classList.add('old');
      old.ariaHidden = 'true';
      setTimeout(() => old.remove(), 300);
    }
  },

  /** A smooth curve through the days that never swings past them. */
  curve(ctx) {
    const { xs, end } = this;
    const ys = DAYS.map((_, i) => this.y(ctx.spring(`day${i}`, WEEK[i]).value));
    const rest = this.y(120);
    const px = [-40, ...xs, end], py = [rest, ...ys, this.beside ? ys[6] : rest];
    const slope = px.slice(1).map((x, i) => (py[i + 1] - py[i]) / (x - px[i]));
    const tangent = px.map((_, i) => {
      const a = slope[i - 1], b = slope[i];
      if (a === undefined || b === undefined || a * b <= 0) return 0;
      return (2 * a * b) / (a + b);
    });
    return (x) => {
      let i = 0;
      while (i < px.length - 2 && x > px[i + 1]) i++;
      const width = px[i + 1] - px[i], t = clamp((x - px[i]) / width);
      const t2 = t * t, t3 = t2 * t;
      return py[i] * (2 * t3 - 3 * t2 + 1) + py[i + 1] * (3 * t2 - 2 * t3)
        + width * (tangent[i] * (t3 - 2 * t2 + t) + tangent[i + 1] * (t3 - t2));
    };
  },

  strands(ctx) {
    const at = this.curve(ctx), saturday = this.xs[6];
    return [{
      at: (u, out) => {
        out.x = lerp(-40, this.end, u);
        out.y = at(out.x);
        const ahead = out.x > saturday;
        out.w = ahead ? 1.5 : 4;
        // The week is over at Saturday. What comes after is quiet.
        if (ahead) out.l = 0.5 * (this.beside ? 1 - (out.x - saturday) / (this.end - saturday) : 1);
      },
    }];
  },

  bead(ctx) {
    return { x: this.xs[6], y: this.y(ctx.spring('day6', WEEK[6]).value), r: 9 };
  },

  draw(ctx, g) {
    const goal = this.y(120), alpha = g.globalAlpha;
    g.save();
    g.strokeStyle = COLORS.muted;
    g.globalAlpha = alpha * 0.4;
    g.setLineDash([2, 7]);
    g.lineCap = 'round';
    g.beginPath();
    g.moveTo(this.xs[0] - 16, goal);
    g.lineTo(this.xs[6] + 16, goal);
    g.stroke();
    g.restore();
    const [red, green, blue] = rgb(COLORS.blue);
    this.xs.forEach((x, i) => {
      const y = this.y(ctx.spring(`day${i}`, WEEK[i]).value);
      const r = (i === 6 ? 4 : 6.5) + 2.5 * ctx.spring(`grip${i}`).to(this.held === i ? 1 : 0).value;
      g.fillStyle = '#000';
      g.beginPath();
      if (i < 6) g.arc(x, y, r + 3.5, 0, Math.PI * 2);
      g.fill();
      g.fillStyle = `rgb(${red},${green},${blue})`;
      g.beginPath();
      g.arc(x, y, r, 0, Math.PI * 2);
      g.fill();
    });
  },

  frame(ctx) {
    const percent = `${Math.round(ctx.spring('overall').value * 100)}%`;
    const figure = ctx.$('.overall b');
    if (figure.textContent !== percent) figure.textContent = percent;
  },
};
