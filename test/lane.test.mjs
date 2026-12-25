// Runs lane/lane.js with stand-in agents, no Claude and no git. Usage: node --test test/lane.test.mjs
import { test } from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'

const source = readFileSync(new URL('../lane/lane.js', import.meta.url), 'utf8')
const example = JSON.parse(readFileSync(new URL('../lane/args.example.json', import.meta.url), 'utf8'))
const AsyncFunction = Object.getPrototypeOf(async () => {}).constructor

const pkg = (id, tier = 'M') => ({ id, tier, brief: `work/x/${id}/brief.md` })
const finding = (id, severity, more = {}) => ({ id, severity, kind: 'defect', where: 'x:1', delta: '-', status: 'new', ...more })
const HIGH = finding('a-R1-01', 'high'), LOW = finding('a-R1-02', 'low')

/**
 * Runs the script. Every agent does its job by default; `on` replaces one: on.reviewer(n, prompt, head) gets the
 * number of the call and returns that agent's result, or undefined for the default. The runner's jobs are
 * on.gate, on.sync and on.note, and they return the marker's text after its name.
 */
async function run({ args = {}, on = {}, strong = 'big', light = 'small' } = {}) {
  const src = source.replace(/^export const meta/m, 'const meta').replaceAll('@STRONG@', strong).replaceAll('@LIGHT@', light)
  const calls = [], logs = [], n = {}
  let head = 'c0', commits = 0
  const next = () => (head = `c${++commits}`)
  const agent = async (prompt, options) => {
    const role = options.agentType.replace('lean-', '')
    const verb = role === 'runner' ? /`wf (gate|lane sync|lane note)/.exec(prompt)[1].replace('lane ', '') : role
    n[verb] = (n[verb] ?? 0) + 1
    calls.push({ role, verb, prompt, options })
    const own = on[verb]?.(n[verb], prompt, head)
    if (own === null || own?.cutOff) return own?.cutOff ? '' : null
    if (role === 'runner') {
      const text = own ?? `exit=0${verb === 'note' ? '' : ` heads=${head}`}`
      return { marker: `WF-${verb.toUpperCase()} ${text}`, exitCode: Number(/exit=(\d)/.exec(text)[1]), summary: 'it failed', risk: false }
    }
    if (own) { if (own.head) head = own.head; return own }
    switch (role) {
      case 'developer': return { status: 'done', head: next(), summary: '', unsure: 'none', blockers: [] }
      case 'fixer': return { head: next(), responseFile: `fix-${n.fixer}-response.md`, blockers: [] }
      case 'reviewer': case 'verifier': return { reviewFile: `R${n.reviewer ?? 0}${n.verifier ?? ''}.md`, firstLine: '', findings: [] }
    }
    throw new Error(`an agent nobody has: ${options.agentType}`)
  }
  const input = { ...example, repos: ['app'], base: 'c0', packages: [pkg('a')], ...args }
  const result = await new AsyncFunction('args', 'agent', 'phase', 'log', src)(input, agent, () => {}, x => logs.push(x))
  const of = verb => calls.filter(c => c.verb === verb)
  return { result, calls, logs, of, order: calls.map(c => c.verb).join(' ') }
}
const finds = (...rounds) => n => rounds[n - 1] && { reviewFile: `R${n}.md`, firstLine: '', findings: rounds[n - 1] }

test('a clean package: build, gate, one review, sync, note', async () => {
  const { result, order } = await run()
  assert.equal(result.status, 'done')
  assert.equal(order, 'developer gate reviewer sync note note')
})

test('a defect is fixed and gated, then the verifier checks the fix delta', async () => {
  const { result, order, of } = await run({ on: { reviewer: finds([HIGH]) } })
  assert.equal(result.status, 'done')
  assert.equal(order, 'developer gate reviewer fixer gate verifier sync note note')
  assert.match(of('verifier')[0].prompt, /Fix delta: c1\.\.c2/)
})

test('round 2 is a full review again for tier L, and after six or more defects in round 1; five in an M are not enough', async () => {
  const some = n => Array.from({ length: n }, (_, i) => finding(`a-R1-${i}`, 'medium'))
  assert.equal((await run({ on: { reviewer: finds(some(6)) } })).order, 'developer gate reviewer fixer gate reviewer sync note note')
  assert.equal((await run({ on: { reviewer: finds(some(5)) } })).order, 'developer gate reviewer fixer gate verifier sync note note')
  assert.equal((await run({ args: { packages: [pkg('a', 'L')] }, on: { reviewer: finds(some(1)) } })).order, 'developer gate reviewer fixer gate reviewer sync note note')
})

test('the models are the ones in models.conf; "inherit" passes none', async () => {
  for (const c of (await run({ on: { reviewer: finds([HIGH]) } })).calls) assert.equal(c.options.model, c.role === 'runner' ? 'small' : 'big', c.role)
  for (const c of (await run({ strong: 'inherit', light: 'inherit' })).calls) assert.ok(!('model' in c.options), c.role)
})

test('a red gate gets two fixers, then stops', async () => {
  const { result, of } = await run({ on: { gate: () => 'exit=1 heads=c1' } })
  assert.equal(result.status, 'gate red')
  assert.equal(of('fixer').length, 2)
})

test('a blocked environment stops the lane, in the gate, the build and the review', async () => {
  assert.equal((await run({ on: { gate: () => 'exit=3' } })).result.status, 'blocked')
  assert.equal((await run({ on: { developer: () => ({ status: 'done', head: 'c0', blockers: ['the database is down'] }) } })).result.status, 'blocked')
  assert.equal((await run({ on: { reviewer: finds([{ ...HIGH, kind: 'blocker', severity: '-' }]) } })).result.status, 'blocked')
})

test('a stalled package saves its open findings, first in the backlog', async () => {
  const same = n => ({ reviewFile: `R${n}.md`, firstLine: '', findings: [{ ...HIGH, status: 'not fixed' }] })
  const { result, of } = await run({ on: { reviewer: same, verifier: () => same(3) } })
  assert.equal(result.status, 'stalled')
  assert.match(of('note').at(-1).prompt, /--backlog 'a-R1-01@R[23]\.md'/)
})

test('a resumed package gets the open findings, and is told to read the rulings', async () => {
  const { of } = await run({ args: { resume: { pkg: 'a' }, carry: { backlog: [{ id: 'a-R1-01', file: 'run1/R3.md' }], toConfirm: [] } } })
  assert.match(of('developer')[0].prompt, /Carry-in to fix first: a-R1-01 \(run1\/R3\.md\)/)
  assert.match(of('developer')[0].prompt, /You continue earlier work.*Owner decisions/)
})

test('a green gate or sync that names no commit is off task: asked once more, then died', async () => {
  for (const verb of ['gate', 'sync']) {
    const { result, of } = await run({ on: { [verb]: () => 'exit=0' } })
    assert.equal(result.status, 'died', verb)
    assert.equal(of(verb).length, 2, verb)
  }
})

test('a merge from another lane is gated from the head before it', async () => {
  const { result, of } = await run({ on: { sync: () => 'exit=0 heads=m1', gate: n => n === 2 ? 'exit=0 heads=m1' : undefined } })
  assert.equal(result.status, 'done')
  assert.equal(result.heads, 'm1')
  assert.match(of('gate')[1].prompt, /--base c1`/)
})

test('a merge conflict stops the lane', async () => {
  assert.equal((await run({ on: { sync: () => 'exit=1' } })).result.status, 'sync conflicts')
})

test('no commit is "not built", also with a space after the comma and when only the gate sees it', async () => {
  const two = { repos: ['api', 'web'], base: 'a0,w0' }
  const dev = head => ({ developer: () => ({ status: 'done', head, summary: '', unsure: '', blockers: [] }) })
  assert.equal((await run({ args: two, on: dev('a0, w0') })).result.status, 'not built')
  assert.equal((await run({ args: two, on: { ...dev('a0'), gate: () => 'exit=0 heads=a0,w0' } })).result.status, 'not built')
})

test('an agent that dies is asked 4 times; the runner is not sent to wf state', async () => {
  const dead = await run({ on: { developer: () => null } })
  assert.equal(dead.result.status, 'died')
  assert.equal(dead.of('developer').length, 4)
  assert.match(dead.of('developer')[1].prompt, /run `wf state 3` first/)
  const { of } = await run({ on: { gate: n => n === 1 ? null : undefined } })
  assert.doesNotMatch(of('gate')[1].prompt, /wf state/)
})

test('after an unblock, the developer and the fixer are told that work may be there', async () => {
  const build = await run({ args: { unblock: [{ pkg: 'a', step: 'build', round: 1, n: 1 }] } })
  assert.match(build.of('developer')[0].prompt, /You continue earlier work: run `wf state 3` first/)
  const fix = await run({ args: { unblock: [{ pkg: 'a', step: 'fix', round: 1, n: 1 }] }, on: { reviewer: finds([HIGH]) } })
  assert.match(fix.of('fixer')[0].prompt, /Part of this may already be done/)
})

test('a low goes to the next package with its response, and is confirmed there', async () => {
  const { result, of } = await run({ args: { packages: [pkg('a'), pkg('b')] }, on: { reviewer: finds([LOW]) } })
  assert.equal(result.status, 'done')
  assert.match(of('reviewer')[1].prompt, /Lows to confirm, fixed or disputed: a-R1-02 \(R1\.md, response fix-1-response\.md\)/)
})

test('a new finding outside the fix delta goes to the next package\'s developer', async () => {
  const out = finding('a-R2-01', 'medium', { delta: 'out' })
  const { result, of } = await run({ args: { packages: [pkg('a'), pkg('b')] }, on: { reviewer: finds([HIGH]), verifier: () => ({ reviewFile: 'R2.md', firstLine: '', findings: [out] }) } })
  assert.equal(result.status, 'done')
  assert.match(of('developer')[1].prompt, /Carry-in to fix first: a-R2-01 \(R2\.md\)/)
})

test('the end of the lane: what is left is fixed and verified; a dead verifier is "died", a new finding "stalled" and saved', async () => {
  const left = { reviewer: finds([LOW]) }
  assert.match((await run({ on: left })).order, /note verifier note$/)
  assert.equal((await run({ on: { ...left, verifier: () => null } })).result.status, 'died')
  const { result, of } = await run({ on: { ...left, verifier: () => ({ reviewFile: 'R-end.md', firstLine: '', findings: [finding('lane-3-01', 'high')] }) } })
  assert.equal(result.status, 'stalled')
  assert.match(of('note').at(-1).prompt, /--backlog 'lane-3-01@R-end\.md'/)
})

test('a note that fails is logged, and named in the result', async () => {
  for (const note of [() => null, () => 'exit=1']) {
    const { result, logs } = await run({ on: { note } })
    assert.equal(result.status, 'done')
    assert.deepEqual(result.unsaved, ['a: done', 'lane-3: lane done'])
    assert.match(logs.join('\n'), /NOT saved/)
  }
  assert.ok(!('unsaved' in (await run()).result))
})

test('the args are checked before any agent runs', async () => {
  await assert.rejects(run({ args: { packages: 'work/lane-3/args.json' } }), /not its path/)
  await assert.rejects(run({ args: { packages: [{ id: 'a', brief: 'b/brief.md' }] } }), /needs a tier/)
})
