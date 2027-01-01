// Shapes of the app's timeline and text, for what scenes draw on the thread's canvas.

export const COLORS = {
  ink: '#ffffff', soft: '#d4d4da', muted: '#9a9aa2', faint: '#5a5a62', hairline: '#1c1c1f',
  blue: '#7fa2ff', green: '#62d2a2', pink: '#f08fa8', cyan: '#5cc8d9', amber: '#e3b25a',
  violet: '#b79cff', coral: '#ff9e7a', lime: '#b8d96a',
};

/** '#7fa2ff' as [127, 162, 255], the way strands take their colour. */
export const rgb = (hex) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16));

/** A logged stretch of time: a capsule on the line. */
export function capsule(g, x0, x1, y, height, color, alpha = 1) {
  const r = height / 2;
  const left = Math.min(x0, x1), width = Math.max(height, Math.abs(x1 - x0));
  g.save();
  g.globalAlpha *= alpha;
  g.fillStyle = '#000';
  g.beginPath();
  g.roundRect(left - 2, y - r - 2, width + 4, height + 4, r + 2);
  g.fill();
  g.fillStyle = color;
  g.beginPath();
  g.roundRect(left, y - r, width, height, r);
  g.fill();
  g.restore();
}

/** An open task: a ring. `fill` is how full it is. */
export function ring(g, x, y, r, color, { alpha = 1, fill = 0, width = 3 } = {}) {
  g.save();
  g.globalAlpha *= alpha;
  g.fillStyle = '#000';
  g.beginPath();
  g.arc(x, y, r + width / 2, 0, Math.PI * 2);
  g.fill();
  g.strokeStyle = color;
  g.lineWidth = width;
  g.beginPath();
  g.arc(x, y, r, 0, Math.PI * 2);
  g.stroke();
  if (fill > 0) {
    g.fillStyle = color;
    g.beginPath();
    g.arc(x, y, r * fill, 0, Math.PI * 2);
    g.fill();
  }
  g.restore();
}

/** A deadline: a fixed diamond. */
export function diamond(g, x, y, r, color, alpha = 1) {
  g.save();
  g.globalAlpha *= alpha;
  g.translate(x, y);
  g.rotate(Math.PI / 4);
  g.fillStyle = '#000';
  g.strokeStyle = color;
  g.lineWidth = 2.5;
  g.beginPath();
  g.roundRect(-r, -r, r * 2, r * 2, 2.5);
  g.fill();
  g.stroke();
  g.restore();
}

/** Text in the app's type. `align`: left, center or right. */
export function label(g, text, x, y, {
  size = 15, weight = 600, color = COLORS.ink, align = 'left', alpha = 1, font = 'Figtree',
} = {}) {
  g.save();
  g.globalAlpha *= alpha;
  g.font = `${weight} ${size}px ${font}, Vazirmatn, sans-serif`;
  g.textAlign = align;
  g.textBaseline = 'middle';
  g.direction = /[\u0600-\u06ff]/.test(text) ? 'rtl' : 'ltr';
  g.fillStyle = color;
  g.fillText(text, x, y);
  g.restore();
}
