// After a compaction Claude Code gives a skill's text back, but only its first 20,000 characters. Usage: node --test test/skill.test.mjs
import { test } from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'

test('SKILL.md stays short enough to come back whole after a compaction', () => {
  const text = readFileSync(new URL('../skills/lean/SKILL.md', import.meta.url), 'utf8')
  assert.ok(text.length < 19000, `${text.length} characters: move something into another file`)
})
