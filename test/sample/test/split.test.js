import test from 'node:test'
import assert from 'node:assert/strict'
import { split } from '../src/split.js'

test('splits evenly', () => assert.deepEqual(split(3000, 3), [1000, 1000, 1000]))
