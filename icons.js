// Original drawings on a 24x24 grid, simple shapes only. "line" icons are strokes, "solid" icons are filled.
const line = d => `<g fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${d}</g>`;
const solid = d => `<g fill="currentColor" stroke="currentColor" stroke-width="1.2" stroke-linejoin="round">${d}</g>`;
const p = d => `<path d="${d}"/>`;
const dots = (y, r, ...xs) => xs.map(x => `<circle cx="${x}" cy="${y}" r="${r}"/>`).join('');
const twice = d => d + `<g transform="rotate(180 12 12)">${d}</g>`;
const heart = 'M12 20.6C5.4 15.4 2.2 12.3 2.2 8.5A5.2 5.2 0 0 1 12 5.9 5.2 5.2 0 0 1 21.8 8.5C21.8 12.3 18.6 15.4 12 20.6Z';
const ribbon = 'M5 3.6H19V20.8L12 15.8 5 20.8Z';
const arrow = 'M13 4.2 22 12 13 19.8V15.6C8.4 15.5 4.9 16.8 2.2 20.2 2.8 13.2 6.4 8.8 13 8.4Z';

module.exports = {
  'solid-heart': solid(p(heart)),
  'solid-comment': `<path fill="currentColor" fill-rule="evenodd" d="M12 2.4C6.2 2.4 1.8 6.1 1.8 10.9S6.2 19.3 12.2 19.4V22.4C18 19.8 22.2 16 22.2 10.9 22.2 6.1 17.8 2.4 12 2.4Z${
    [7, 12, 17].map(x => `M${x - 1.4} 11a1.4 1.4 0 1 0 2.8 0 1.4 1.4 0 1 0-2.8 0Z`).join('')}"/>`,
  'solid-bookmark': solid(p(ribbon)),
  'solid-share': solid(p(arrow)),
  'line-heart': line(p(heart)),
  'line-bubble': line(p('M20.4 16.6A9.4 9.4 0 1 0 16.8 20.3L21.4 21.5Z')),
  'line-repost': line(twice(p('M4 13.2V9.6A3.6 3.6 0 0 1 7.6 6H16.4M12.9 2.5 16.4 6 12.9 9.5'))),
  'line-plane': line(p('M2.4 3.6H21.6L12 20.4 9.4 10.6ZM9.4 10.6 21.6 3.6')),
  'line-comment': line(p('M5 3H19A3 3 0 0 1 22 6V16A3 3 0 0 1 19 19H13.6L8 22V19H5A3 3 0 0 1 2 16V6A3 3 0 0 1 5 3ZM7 9H17M7 13H13')),
  'line-bookmark': line(p('M5.5 3H18.5A1.5 1.5 0 0 1 20 4.5V21L12 16.4 4 21V4.5A1.5 1.5 0 0 1 5.5 3Z')),
  'line-share': line(p(arrow)),
  'line-remix': line(twice(p('M2.6 9.4A9.8 9.8 0 0 1 20.8 7.6M21.8 3.4V8H17.2')) + p('M12 8.2V15.8M8.2 12H15.8')),
  'line-search': line('<circle cx="10.8" cy="10.8" r="7.6"/>' + p('M16.4 16.4 21.6 21.6')),
  'more-across': `<g fill="currentColor">${dots(12, 1.7, 5.6, 12, 18.4)}</g>`,
  'more-down': `<g fill="currentColor" transform="rotate(90 12 12)">${dots(12, 2, 5.6, 12, 18.4)}</g>`,
  'person': '<g fill="currentColor"><circle cx="12" cy="8.6" r="4.2"/><path d="M3.4 24C3.4 18 7 15 12 15S20.6 18 20.6 24Z"/></g>',
  'note': '<g fill="currentColor"><circle cx="6.4" cy="18.2" r="3.4"/><circle cx="17.2" cy="16" r="3.4"/><path d="M7.8 5.6 20.6 3V16H18.6V8L9.8 9.8V18.2H7.8Z"/></g>',
};
