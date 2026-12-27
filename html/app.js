const root = document.getElementById('rep')
const S = { labels: {}, tracks: [], perks: [], history: [], name: '', tab: 'standing', boardTrack: null, board: [], boardBusy: false }
let body, tabBtns = {}

const t = (key, ...args) => {
  let text = S.labels[key] ?? key
  for (const a of args) text = text.replace('%s', a)
  return text
}

function h(tag, props, ...kids) {
  const el = document.createElement(tag)
  for (const [k, v] of Object.entries(props || {})) {
    if (v === undefined || v === null || v === false) continue
    if (k === 'class') el.className = v
    else if (k === 'text') el.textContent = v
    else if (k.startsWith('on')) el.addEventListener(k.slice(2), v)
    else if (k.includes('-')) el.setAttribute(k, v)
    else el[k] = v
  }
  for (const kid of kids.flat()) if (kid !== null && kid !== undefined && kid !== false) el.append(kid)
  return el
}

const NS = 'http://www.w3.org/2000/svg'
const ICONS = {
  users: [['circle', { cx: 9, cy: 8, r: 3 }], ['path', { d: 'M3 20c0-3.3 2.7-6 6-6s6 2.7 6 6' }], ['circle', { cx: 17, cy: 9, r: 2.5 }], ['path', { d: 'M17 14c2.5 0 4.5 2 4.5 5' }]],
  coins: [['ellipse', { cx: 12, cy: 6, rx: 7, ry: 3 }], ['path', { d: 'M5 6v6c0 1.7 3.1 3 7 3s7-1.3 7-3V6' }], ['path', { d: 'M5 12v6c0 1.7 3.1 3 7 3s7-1.3 7-3v-6' }]],
  mask: [['path', { d: 'M3 8c3-2 15-2 18 0v4c0 4-4 7-9 7s-9-3-9-7z' }], ['path', { d: 'M8 12h2M14 12h2' }]],
  shield: [['path', { d: 'M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z' }]],
  check: [['path', { d: 'M5 12l5 5 9-10' }]],
  lock: [['rect', { x: 5, y: 11, width: 14, height: 9, rx: 2 }], ['path', { d: 'M8 11V8a4 4 0 018 0v3' }]],
  x: [['path', { d: 'M6 6l12 12M18 6L6 18' }]],
}
function icon(name, size = 22) {
  const svg = document.createElementNS(NS, 'svg')
  svg.setAttribute('viewBox', '0 0 24 24')
  svg.setAttribute('width', size)
  svg.setAttribute('height', size)
  svg.setAttribute('fill', 'none')
  svg.setAttribute('stroke', 'currentColor')
  svg.setAttribute('stroke-width', '1.8')
  svg.setAttribute('stroke-linecap', 'round')
  svg.setAttribute('stroke-linejoin', 'round')
  svg.setAttribute('aria-hidden', 'true')
  for (const [tag, attrs] of ICONS[name] || []) {
    const el = document.createElementNS(NS, tag)
    for (const [k, v] of Object.entries(attrs)) el.setAttribute(k, v)
    svg.append(el)
  }
  return svg
}

async function post(name, data = {}) {
  try {
    const res = await fetch(`https://${GetParentResourceName()}/${name}`, { method: 'POST', body: JSON.stringify(data) })
    return (await res.json()) || {}
  } catch {
    return { ok: false, err: 'err_generic' }
  }
}

// A sign is always shown, so a gain or a loss never depends on colour alone.
const signed = n => (n > 0 ? '+' : n < 0 ? '\u2212' : '') + Math.abs(n).toLocaleString()
const trackLabel = id => t('track_' + id)

function levelPill(level, title) {
  const cls = level > 0 ? 'pill up' : level < 0 ? 'pill down' : 'pill'
  return h('span', { class: cls }, h('span', { class: 'lv', text: signed(level) }), h('span', { text: t(title) }))
}

function trackCard(tr) {
  const span = tr.to === null || tr.to === undefined ? null : tr.to - tr.from
  const pct = span ? Math.max(0, Math.min(100, Math.round(((tr.points - tr.from) / span) * 100))) : 100
  const neg = tr.points < 0
  return h('section', { class: 'card' },
    h('div', { class: 'card-head' },
      h('div', { class: neg ? 'ico down' : 'ico' }, icon(tr.icon)),
      h('div', { class: 'grow' }, h('div', { class: 'name', text: trackLabel(tr.id) }), h('div', { class: 'desc', text: t('track_' + tr.id + '_desc') })),
      h('div', { class: 'pts' }, h('div', { class: neg ? 'num down' : 'num', text: signed(tr.points) }), h('div', { class: 'unit', text: t('points') }))),
    h('div', { class: 'lvrow' }, levelPill(tr.level, tr.title),
      h('span', { class: 'next', text: tr.to === null || tr.to === undefined ? t('max_level') : t('next_level', tr.to.toLocaleString(), t(tr.nextTitle)) })),
    h('div', { class: 'bar', role: 'progressbar', 'aria-valuemin': 0, 'aria-valuemax': 100, 'aria-valuenow': pct, 'aria-label': trackLabel(tr.id) },
      h('div', { class: neg ? 'fill down' : 'fill', style: `width:${pct}%` })))
}

function perkRow(p) {
  return h('div', { class: p.unlocked ? 'perk on' : 'perk' },
    h('span', { class: 'perk-ico' }, icon(p.unlocked ? 'check' : 'lock', 18)),
    h('div', { class: 'grow' }, h('div', { class: 'name', text: t('perk_' + p.name) }),
      h('div', { class: 'desc', text: p.unlocked ? t('perk_unlocked') : t('perk_needs', trackLabel(p.track), t(p.levelTitle)) })))
}

function renderStanding() {
  body.replaceChildren(...[
    h('div', { class: 'grid' }, S.tracks.map(trackCard)),
    S.perks.length ? h('h3', { text: t('perks') }) : null,
    h('div', { class: 'perks' }, S.perks.map(perkRow))].filter(Boolean))
}

function renderHistory() {
  const list = h('div', { class: 'list' })
  if (!S.history.length) list.append(h('div', { class: 'empty', text: t('no_history') }))
  for (const row of S.history) {
    const rk = 'reason_' + row.reason
    list.append(h('div', { class: 'row' },
      h('div', { class: 'grow' },
        h('div', { text: `${trackLabel(row.track)} \u00b7 ${S.labels[rk] ?? row.reason}` }),
        h('div', { class: 'when', text: new Date(row.created * 1000).toLocaleString() })),
      h('div', { class: row.delta > 0 ? 'amt up' : row.delta < 0 ? 'amt down' : 'amt', text: signed(row.delta) })))
  }
  body.replaceChildren(list)
}

async function loadBoard(track) {
  if (S.boardBusy) return
  S.boardTrack = track
  S.boardBusy = true
  const res = await post('board', { track })
  S.boardBusy = false
  S.board = res.ok ? res.rows || [] : []
  if (S.tab === 'board') renderBoard()
}

function renderBoard() {
  const tracks = S.tracks.filter(x => x.board)
  const pick = h('div', { class: 'tabs small' }, tracks.map(x =>
    h('button', { class: x.id === S.boardTrack ? 'btn on' : 'btn', text: trackLabel(x.id), onclick: () => loadBoard(x.id) })))
  const list = h('div', { class: 'list' })
  if (!S.board.length) list.append(h('div', { class: 'empty', text: t('no_board') }))
  S.board.forEach((r, i) => {
    list.append(h('div', { class: r.me ? 'row me' : 'row' },
      h('div', { class: 'rank', text: `#${i + 1}` }),
      h('div', { class: 'grow' }, h('div', { text: r.me ? `${r.name} (${t('you')})` : r.name }), h('div', { class: 'when', text: t(r.title) })),
      h('div', { class: 'amt up', text: signed(r.points) })))
  })
  body.replaceChildren(...[tracks.length ? pick : null, list].filter(Boolean))
}

function setTab(tab) {
  S.tab = tab
  for (const [k, btn] of Object.entries(tabBtns)) btn.className = k === tab ? 'btn on' : 'btn'
  if (tab === 'standing') renderStanding()
  else if (tab === 'history') renderHistory()
  else {
    const first = S.tracks.find(x => x.board)
    if (first && !S.boardTrack) loadBoard(first.id)
    renderBoard()
  }
}

function render() {
  tabBtns = {
    standing: h('button', { class: 'btn', text: t('tab_standing'), onclick: () => setTab('standing') }),
    history: h('button', { class: 'btn', text: t('tab_history'), onclick: () => setTab('history') }),
    board: h('button', { class: 'btn', text: t('tab_board'), onclick: () => setTab('board') }),
  }
  body = h('div', { class: 'body' })
  root.replaceChildren(h('div', { class: 'screen' },
    h('div', { class: 'head' },
      h('div', { class: 'logo' }, icon('users', 22)),
      h('div', { class: 'grow' }, h('h2', { text: t('title') }), h('div', { class: 'who', text: S.name })),
      h('button', { class: 'btn small', title: t('close'), 'aria-label': t('close'), onclick: () => post('close') }, icon('x', 16))),
    h('div', { class: 'tabs' }, tabBtns.standing, tabBtns.history, tabBtns.board),
    body))
  setTab('standing')
}

window.addEventListener('message', e => {
  const d = e.data || {}
  if (d.action === 'show') {
    S.labels = d.labels || {}
    S.tracks = d.tracks || []
    S.perks = d.perks || []
    S.history = d.history || []
    S.name = d.name || ''
    S.tab = 'standing'
    S.boardTrack = null
    S.board = []
    render()
    root.hidden = false
  } else if (d.action === 'hide') {
    root.hidden = true
  }
})

document.addEventListener('keydown', e => { if (e.key === 'Escape') post('close') })
