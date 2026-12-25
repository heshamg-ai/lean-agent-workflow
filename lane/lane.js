export const meta = { name: 'lane', description: 'Build, gate, review and fix the packages of one lane' }

// Input: the JSON in work/lane-<n>/args.json. The lane session passes it as an object; through the saved-workflow
// skill it may arrive as a JSON string. A path string would leave every field undefined, so stop before any agent runs.
// { n, dir, repos, base, packages: [{ id, tier, brief }], handoffCalls, resume: { pkg },
//   unblock: [{ pkg, step, round, n }], moreSessions: { <pkg id>: <k> }, carry: { backlog, toConfirm }, abArm }
const lane = typeof args === 'string' && args.trim().startsWith('{') ? JSON.parse(args) : args
if (!lane || typeof lane !== 'object' || !Array.isArray(lane.packages))
  throw new Error('args must be the JSON in work/lane-<n>/args.json, not its path')
if (lane.packages.some(p => !['S', 'M', 'L'].includes(p.tier))) throw new Error('every package needs a tier: S, M or L')
const num = x => (x === null || x === undefined || x === '' || isNaN(Number(x))) ? undefined : Number(x)  // "4" from bash

const MAX_ROUNDS = { S: 2, M: 3, L: 5 }
const MAX_DEV_SESSIONS = 8                    // the owner can allow up to 4 more for one package (moreSessions)
const HANDOFF_CALLS = num(lane.handoffCalls) ?? 100

// Models: aliases or full model IDs; a per-call model outranks the role file. abArm (a model) tries a cheaper
// developer and fixer on S and M packages, and a cheaper verifier in M's round 3.
// From .claude/skills/lean/models.conf. "inherit" means the session's own model: then no model is passed.
const own = m => m === 'inherit' ? undefined : m
const STRONG = own('@STRONG@'), LIGHT = own('@LIGHT@')
const MODEL = { developer: STRONG, reviewer: STRONG, verifier: STRONG, fixer: STRONG, runner: LIGHT }
const modelFor = (pkg, role, round) =>
  lane.abArm && pkg.tier !== 'L' &&
  (role === 'developer' || role === 'fixer' || (role === 'verifier' && pkg.tier === 'M' && round === 3))
    ? lane.abArm : MODEL[role]

// Result schemas: the same fields as the role files' results. Paths are relative, with forward slashes.
const str = { type: 'string' }
const BLOCKERS = { type: 'array', items: str, description: 'environment problems; an empty array if none' }
const DEV = { type: 'object', required: ['status', 'head'], properties: {
  status: { enum: ['done', 'handoff'] }, head: str, summary: str, tests: str, unsure: str, blockers: BLOCKERS } }
const FINDING = { type: 'object', required: ['id', 'severity', 'kind', 'delta', 'status'], properties: {
  id: str, severity: { enum: ['critical', 'high', 'medium', 'low', '-'] },
  kind: { enum: ['defect', 'preference', 'blocker'] }, where: str, delta: { enum: ['in', 'out', '-'] },
  status: { enum: ['new', 'not fixed', 'dispute rejected'] } } }
const REVIEW = { type: 'object', required: ['reviewFile', 'findings'], properties: {
  reviewFile: str, firstLine: str, findings: { type: 'array', items: FINDING } } }
const FIX = { type: 'object', required: ['head', 'responseFile'], properties: { head: str, responseFile: str, blockers: BLOCKERS } }
const RUN = { type: 'object', required: ['marker', 'exitCode'], properties: {
  marker: { type: 'string', description: 'the last line the command printed' },
  exitCode: { type: 'integer', description: 'the exit code in that marker line' },
  summary: { type: 'string', description: 'up to 20 lines: what failed, or what blocked it' },
  risk: { type: 'boolean', description: 'true if a line of the output starts with RISK:' },
  heads: { type: 'string', description: 'the heads= value of the marker line' } } }
const blockersOf = r => (r?.blockers ?? []).filter(b => b && !/^\s*none\s*$/i.test(b))

// tryAgent: up to 4 attempts. With a schema, an agent stopped by its role file's maxTurns makes agent() throw
// "... without calling StructuredOutput ..." (seen on 2.1.294); uncaught, that fails the whole run. A cut-off comes
// back at once, since a retry would hit the same limit. The error names a missing StructuredOutput call, not
// maxTurns, so it counts as a cut-off only for roles whose role file sets maxTurns; for the others it's a failure.
// Retries are labeled "(try n)": the runtime itself adds "(retry n)" to an agent it restarts after a stall.
const CUT_OFF_ERROR = 'without calling StructuredOutput'
const HAS_MAX_TURNS = new Set(['developer', 'verifier', 'runner'])
async function tryAgent(role, prompt, opts) {
  for (let attempt = 1; attempt <= 4; attempt++) {
    // Not for the runner: `wf state` prints the last gate line, and it could return that old line as its own.
    const p = attempt === 1 ? prompt : role === 'runner' ? `${prompt}\n(attempt ${attempt})`
      : `${prompt}\nAn earlier attempt stopped early: run \`wf state ${lane.n}\` first.`
    const o = attempt === 1 ? opts : { ...opts, label: `${opts.label} (try ${attempt})` }
    try {
      const r = await agent(p, o)
      if (r != null) return r                                     // null: stopped or failed, so try again
    } catch (e) {
      if (String(e?.message).includes(CUT_OFF_ERROR) && HAS_MAX_TURNS.has(role)) return { cutOff: true }
    }                                                             // any other error counts like null
  }
  return null
}
const cutOff = x => x?.cutOff === true || x === ''

// The label lets `wf lane relaunch` tell first attempts from retries in the run's journal.
const call = (pkg, role, task, schema, round) =>
  tryAgent(role, `Your task: ${task}`,
    { agentType: `lean-${role}`, ...(modelFor(pkg, role, round) ? { model: modelFor(pkg, role, round) } : {}), schema, label: `${role} ${pkg.id} r${round ?? 0}` })

// Where the run is, for `wf lane note` and `wf lane unblock`. Steps and their rounds: build (the developer session), gate
// (the review round; 0 after the build; sync after a sync; end), review and fix (the round), sync (0), end (1 fixer, 2 verifier).
let at = { step: 'build', round: 1 }
// After a stop, `wf lane unblock` adds { pkg, step, round, n } with the next n. Only the prompts of that step change,
// so a relaunch returns the saved results before it, and reruns that step and everything after it.
const unblocked = (pkg, step, round) =>
  (lane.unblock ?? []).filter(e => e.pkg === pkg.id && e.step === step && String(e.round) === String(round)).pop()
const tag = (pkg, step, round) => {
  at = { step, round }
  const u = unblocked(pkg, step, round)
  return u ? ` (unblock ${u.n})` : ''
}
// For the roles that change code: after a stop, part of this step may already be there.
const again = (pkg, step, round) =>
  unblocked(pkg, step, round) ? ` Part of this may already be done: run \`wf state ${lane.n}\` first, and go on from there.` : ''

// The runner must return the command's marker line; otherwise it went off task or was cut off. One more try.
// `note` names the round, head or package the command is for, so no two runner calls send the same prompt.
// The heads come from the marker line itself. A green gate or sync without them is off task: without the check, a
// merge could pass with no gate.
const headsOf = marker => /\bheads=([^\s,]+(?:,[^\s,]+)*)/.exec(marker ?? '')?.[1]
async function run(pkg, command, kind, step, round, note = '') {
  for (let attempt = 1; attempt <= 2; attempt++) {
    const r = await call(pkg, 'runner', `run \`${command}\`${note}${attempt > 1 ? ' (second try)' : ''}` + tag(pkg, step, round), RUN, round)
    if (r && r.marker?.startsWith(kind) && r.marker.includes(`exit=${r.exitCode}`)) {
      const heads = headsOf(r.marker)
      if (heads || r.exitCode !== 0 || kind === 'WF-NOTE') return { ...r, heads }
    }
  }
  return null
}

// Findings carried between packages. The script has no file or shell access, so they live in variables, and
// `wf lane note` saves them for `wf resume`. Items are { id, file, response }: the finding's ID, its review file, and the
// fixer's response if there is one.
let backlog = lane.carry?.backlog ?? []          // medium and low findings outside a fix delta: fixed next
let toConfirm = lane.carry?.toConfirm ?? []      // lows fixed or disputed: the next round-1 reviewer confirms them
let open = []                                    // what still blocks the current package: saved with the backlog at a stop
const unsaved = []                               // notes that failed: named in the result
let carryIn = [], confirmIn = []                 // what the current package took over
const list = xs => xs.map(f => `${f.id} (${f.file}${f.response ? `, response ${f.response}` : ''})`).join('; ')
const safe = s => String(s).replace(/\\/g, '/').replace(/[^\w./@,-]/g, '')

// Prompts. Each one names what makes it unique: the package, the session, the round, the head or the try.
const dirOf = pkg => pkg.brief.slice(0, pkg.brief.lastIndexOf('/'))
const repo = ` Work in ${lane.dir ?? '.'}, and run the config's commands from there; paths that start with work/ begin at the workspace root.`
// Commits are one per repo, comma-separated, in the order of lane.repos (wf/config.sh). Prompts name each repo.
const REPOS = Array.isArray(lane.repos) && lane.repos.length > 1 ? lane.repos : null
const parts = h => String(h ?? '').split(',').map(x => x.trim())
const part = (h, i) => parts(h)[i]
const commits = h => REPOS ? REPOS.map((r, i) => `${r} ${part(h, i)}`).join('; ') : h
const range = (from, to) => REPOS ? REPOS.map((r, i) => `${r} ${part(from, i)}..${part(to, i)}`).join('; ') : `${from}..${to}`
const buildPrompt = (pkg, from, o) =>
  `build package ${pkg.id}, developer session ${o.session}. Brief: ${pkg.brief}. Package folder: ${dirOf(pkg)}. ` +
  `Base commit: ${commits(from)}. Tool-call limit: ${HANDOFF_CALLS}.` + repo +
  (o.continuing ? ` You continue earlier work: ${o.stateFirst ? `run \`wf state ${lane.n}\` first, then ` : ''}read the brief (the owner's rulings are under Owner decisions) and ${dirOf(pkg)}/handoff.md, if it's there.` : '') +
  (carryIn.length ? ` Carry-in to fix first: ${list(carryIn)}.` : '')
const reviewPrompt = (pkg, round, from, head, last, dev) =>
  `review package ${pkg.id}, round ${round}. Brief: ${pkg.brief}. Package folder: ${dirOf(pkg)}. Diff: ${range(from, head)}.` + repo +
  (round === 1 ? ` Developer's summary: ${dev?.summary ?? '-'}. Unsure: ${dev?.unsure ?? '-'}.` : '') +
  (round === 1 && carryIn.length ? ` Carry-in the developer had to fix: ${list(carryIn)}.` : '') +
  (round === 1 && confirmIn.length ? ` Lows to confirm, fixed or disputed: ${list(confirmIn)}.` : '') +
  (last ? ` Previous review: ${last.review.reviewFile}. Response: ${last.response}. Fix delta: ${range(last.from, head)}.` : '')
const verifyPrompt = (pkg, round, last, head) =>
  `verify package ${pkg.id}, round ${round}. Brief: ${pkg.brief}. Package folder: ${dirOf(pkg)}. Previous review: ${last.review.reviewFile}. ` +
  `Response: ${last.response}. Fix delta: ${range(last.from, head)}.` + repo
const repeats = h => Object.entries(h).filter(([, v]) => v.length > 1)
  .map(([id, v]) => `${id}: ${v.filter(e => e.response).map(e => `${e.review} -> ${e.response} @ ${e.commit}`).join(', ')}`).join('; ')
const fixPrompt = (pkg, r, history) =>
  `fix the findings in ${r.reviewFile} for package ${pkg.id}. Package folder: ${dirOf(pkg)}.` + repo +
  (history && repeats(history) ? ` These IDs keep coming back; read their history first: ${repeats(history)}.` : '')
const gateFixPrompt = (pkg, summary) =>
  `fix the red gate of package ${pkg.id}. Package folder: ${dirOf(pkg)}.${repo} Failures: ${summary}`
// Hashes may come short from an agent and full from git, so compare them as prefixes, repo by repo.
const sameHeads = (a, b) => {
  const x = parts(a), y = parts(b)
  return x.length === y.length && x.every((h, i) => h && y[i] && (h.startsWith(y[i]) || y[i].startsWith(h)))
}
const moved = (r, from) => !!r?.head && !sameHeads(r.head, from)

// Every end of a package is saved by one runner call (`wf lane note`); details show in /workflows through log().
async function note(pkg, status) {
  const ids = xs => safe([...new Set(xs.map(f => `${f.id}@${f.file}`))].join(','))
  const where = at
  const ok = await run(pkg, `wf lane note ${lane.n} ${safe(pkg.id)} '${status}' --at ${safe(where.step)}:${safe(where.round)}` +
    ` --base ${safe(laneHead)} --backlog '${ids([...open, ...carryIn, ...backlog])}' --confirm '${ids([...confirmIn, ...toConfirm])}'`,
    'WF-NOTE', 'note', 'note')                     // labeled "runner <pkg> rnote", so `wf lane relaunch` can skip notes
  if (ok?.exitCode !== 0) { unsaved.push(`${pkg.id}: ${status}`); log(`${pkg.id}: the note "${status}" was NOT saved; the backlog and the open findings are only in the review files`) }
  at = where
}
async function stop(pkg, status, ...why) {
  const w = why.map(x => typeof x === 'string' ? x : JSON.stringify(x)).join('; ')
  const where = at
  log(`${pkg.id}: ${status} at ${where.step} ${where.round}${w ? ` (${w})` : ''}`)
  await note(pkg, status)
  return { lane: lane.n, pkg: pkg.id, status, at: where, why: w, ...(unsaved.length ? { unsaved } : {}) }
}

// Gate: exit 0 green, 1 red (a fixer, up to 2 tries), 3 blocked (environment). `from` is the package's start
// (the lane head after the last sync), so work merged in from other lanes never counts as this package's diff.
async function gate(pkg, head, round, from) {
  for (let attempt = 0; attempt < 3; attempt++) {
    const g = await run(pkg, `wf gate ${lane.n} --package --base ${from}`, 'WF-GATE', 'gate', round,
      ` (round ${round}, head ${head}, run ${attempt + 1})`)
    if (!g) return { died: 'runner off task or failed' }
    if (g.risk && pkg.tier !== 'L') pkg.tier = 'L'                         // a risk file or permission check
    if (g.exitCode === 0) return { head: g.heads || head }                // the tree it checked, also after a manual fix
    if (g.exitCode === 3) return { blocked: g.summary }
    if (attempt < 2) {
      const f = await call(pkg, 'fixer', gateFixPrompt(pkg, g.summary) +
        ` (round ${round}, gate try ${attempt + 1}, head ${head})` + tag(pkg, 'gate', round) + again(pkg, 'gate', round), FIX, round)
      if (!f) return { died: 'fixer' }
      if (blockersOf(f).length) return { blocked: blockersOf(f).join('; ') }
      head = f.head
    }
  }
  return { red: true }
}
const ended = (pkg, g) =>
  g.died ? stop(pkg, 'died', g.died) : g.blocked ? stop(pkg, 'blocked', g.blocked) : stop(pkg, 'gate red')

// Developer: hands off after HANDOFF_CALLS tool calls, with a commit; a maxTurns cut-off counts as a handoff.
// A package that `wf resume` restarted continues from handoff.md, with the sessions the owner allowed, or 8.
async function build(pkg, from) {
  const resumed = lane.resume?.pkg === pkg.id
  const more = num(lane.moreSessions?.[pkg.id])
  const max = resumed ? (more ?? MAX_DEV_SESSIONS) : MAX_DEV_SESSIONS + (more ?? 0)
  let dev = null, continuing = resumed, stateFirst = resumed
  for (let s = 1; s <= max; s++) {
    if (unblocked(pkg, 'build', s)) continuing = stateFirst = true
    dev = await call(pkg, 'developer', buildPrompt(pkg, from, { continuing, stateFirst, session: s }) + tag(pkg, 'build', s), DEV)
    stateFirst = cutOff(dev)
    if (stateFirst) { continuing = true; continue }
    if (!dev || dev.status !== 'handoff' || blockersOf(dev).length) return dev
    continuing = true
  }
  return { status: 'too many sessions', sessions: max }
}

let laneHead = lane.base                         // one commit per repo, comma-separated: the start of the next package
let lastStart = lane.base                        // the start of the last package this run built
for (const pkg of lane.packages) {               // `wf resume` drops finished packages from args.json
  phase(pkg.id)
  carryIn = backlog; confirmIn = toConfirm; backlog = []; toConfirm = []; open = []; lastStart = laneHead
  const dev = await build(pkg, laneHead)
  if (!dev) return stop(pkg, 'died', 'developer')
  if (blockersOf(dev).length) return stop(pkg, 'blocked', blockersOf(dev))
  if (dev.status === 'too many sessions')
    return stop(pkg, 'stalled', `${dev.sessions} developer sessions: split the package, or allow up to 4 more`)
  if (!moved(dev, laneHead)) return stop(pkg, 'not built')
  let g = await gate(pkg, dev.head, 0, laneHead)
  if (!g.head) return ended(pkg, g)
  let head = g.head
  if (sameHeads(head, laneHead)) return stop(pkg, 'not built')               // the gate saw no commit, whatever the developer said

  let last = null, counts = [], history = {}, flats = 0
  for (let round = 1; ; round++) {
    const full = round === 1 || (round === 2 && (pkg.tier === 'L' || counts[0] >= 6))   // round 2: the whole package again for tier L, and after a big round 1
    const role = full ? 'reviewer' : 'verifier'
    const r = full
      ? await call(pkg, role, reviewPrompt(pkg, round, laneHead, head, last, dev) + tag(pkg, 'review', round), REVIEW, round)
      : await call(pkg, role, verifyPrompt(pkg, round, last, head) + tag(pkg, 'review', round), REVIEW, round)
    if (cutOff(r)) return stop(pkg, 'stalled', `${role} cut off by maxTurns`)            // a rerun would hit it again
    if (!r) return stop(pkg, 'died', 'review')
    if (r.findings.some(f => f.kind === 'blocker')) return stop(pkg, 'blocked', r.reviewFile)  // no round used

    // Backlog: new medium and low findings outside the fix delta, from round 2 on. Old open findings always block.
    const toBacklog = r.findings.filter(f => f.kind === 'defect' && round > 1 && f.status === 'new' &&
      f.delta === 'out' && ['medium', 'low'].includes(f.severity))
    backlog.push(...toBacklog.map(f => ({ id: f.id, file: r.reviewFile })))
    const defects = r.findings.filter(f => f.kind === 'defect' && !toBacklog.includes(f))
    counts.push(defects.length)
    for (const f of defects) (history[f.id] = history[f.id] || []).push({ review: r.reviewFile })

    open = defects.map(f => ({ id: f.id, file: r.reviewFile }))
    if (defects.length === 0) break                                          // done
    const onlyLows = defects.every(d => d.severity === 'low')
    if (!onlyLows && round >= MAX_ROUNDS[pkg.tier]) return stop(pkg, 'stalled', 'max rounds', counts)
    const flat = !onlyLows && round > 1 && counts[round - 1] >= counts[round - 2]
    if (flat && ++flats >= 2) return stop(pkg, 'stalled', 'second flat round', counts)

    const fix = await call(pkg, 'fixer', fixPrompt(pkg, r, flat ? history : null) + tag(pkg, 'fix', round) + again(pkg, 'fix', round), FIX, round)
    if (!fix) return stop(pkg, 'died', 'fixer')
    if (blockersOf(fix).length) return stop(pkg, 'blocked', blockersOf(fix))
    const changed = moved(fix, head)                                         // no commit: only disputes, ruled next round
    for (const f of defects) Object.assign(history[f.id][history[f.id].length - 1],
      { response: fix.responseFile, commit: changed ? fix.head : 'no commit' })
    last = { review: r, response: fix.responseFile, from: head }             // the fix delta starts here
    if (changed) {
      g = await gate(pkg, fix.head, round, laneHead)
      if (!g.head) return ended(pkg, g)
      head = g.head
    }
    if (onlyLows) {                                                          // also at the max
      toConfirm.push(...defects.map(f => ({ id: f.id, file: r.reviewFile, response: fix.responseFile })))
      open = []
      break
    }
  }

  const s = await run(pkg, `wf lane sync ${lane.n}`, 'WF-SYNC', 'sync', 0, ` (after ${pkg.id})`)  // merge main if it moved
  if (!s) return stop(pkg, 'died', 'runner off task or failed')
  if (s.exitCode !== 0) return stop(pkg, 'sync conflicts', s.summary)
  laneHead = s.heads
  if (!sameHeads(laneHead, head)) {                                          // the target branch moved: check the merge,
    const g2 = await gate(pkg, laneHead, 'sync', head)                       // with the end-to-end tests of what came in
    if (!g2.head) return ended(pkg, g2)
    laneHead = g2.head
  }
  carryIn = []; confirmIn = []
  await note(pkg, 'done')
}

// End of lane: a fixer for the backlog left over, then one verify round that also confirms the carried lows.
// It runs whenever something is left, also when `wf resume` left no package. Its notes and files use the id lane-<n>
// and the folder work/lane-<n>. Then `wf lane merge <n>` in a terminal.
open = []
const endPkg = { id: `lane-${lane.n}`, tier: 'L', brief: `work/lane-${lane.n}/end.md` }
if (backlog.length || toConfirm.length) {
  phase('end of lane')
  let head = laneHead
  if (backlog.length) {
    const fix = await call(endPkg, 'fixer', `fix the backlog of lane ${lane.n}, each at the root with a test: ${list(backlog)}. ` +
      `Write the response to ${dirOf(endPkg)}/R-end-response.md.${repo}` + tag(endPkg, 'end', 1) + again(endPkg, 'end', 1), FIX, 'end')
    if (!fix) return stop(endPkg, 'died', 'end-of-lane fixer')
    if (blockersOf(fix).length) return stop(endPkg, 'blocked', blockersOf(fix))
    if (moved(fix, head)) {
      const g = await gate(endPkg, fix.head, 'end', laneHead)
      if (!g.head) return ended(endPkg, g)
      head = g.head
    }
  }
  const v = await call(endPkg, 'verifier', `verify the end of lane ${lane.n}: these are fixed at the root, each with a test, or rightly disputed: ` +
    `${list([...backlog, ...toConfirm])}. Diff: ${range(lastStart, head)}. Write ${dirOf(endPkg)}/R-end.md.${repo}` +
    tag(endPkg, 'end', 2), REVIEW, 'end')
  if (cutOff(v)) return stop(endPkg, 'stalled', 'end-of-lane verifier cut off by maxTurns')
  if (!v) return stop(endPkg, 'died', 'end-of-lane verifier')
  if (v.findings.some(f => f.kind === 'blocker')) return stop(endPkg, 'blocked', v.reviewFile)
  open = v.findings.filter(f => f.kind !== 'preference').map(f => ({ id: f.id, file: v.reviewFile }))
  if (open.length) return stop(endPkg, 'stalled', 'end-of-lane findings', v.reviewFile)
  backlog = []; toConfirm = []
  laneHead = head
}
await note(endPkg, 'lane done')
return { lane: lane.n, status: 'done', heads: laneHead, ...(unsaved.length ? { unsaved } : {}) }
