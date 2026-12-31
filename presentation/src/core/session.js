// What this audience did: when the presentation was opened and how long each scene
// was on screen. The last scene draws it as Disciline would. Nothing leaves the page.

export class Session {
  constructor() {
    this.startedAt = new Date();
    this.visits = [];
  }

  enter(id, title) {
    const now = Date.now();
    this.close(now);
    this.visits.push({ id, title, start: now, end: null });
  }

  close(now = Date.now()) {
    const last = this.visits.at(-1);
    if (last && last.end === null) last.end = now;
  }

  /** Milliseconds since the start. */
  get elapsed() { return Date.now() - this.startedAt.getTime(); }

  /** Visits with their open end closed at this moment. */
  get spans() {
    const now = Date.now();
    return this.visits.map((visit) => ({ ...visit, end: visit.end ?? now }));
  }
}
