#!/usr/bin/env node
import { split } from './split.js'

const [total, people] = process.argv.slice(2)
const shares = split(Number(total) * 100, Number(people))
shares.forEach((s, i) => console.log(`Person ${i + 1}: ${(s / 100).toFixed(2)}`))
