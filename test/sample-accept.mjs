// test/sample-accept.mjs <the sample's folder>: the sample's task, checked from outside. The run never sees this file.
// 300 made-up bills and lists of names, the same ones each time, then the wrong input the task names.
import { spawnSync } from 'node:child_process';
let seed = 20261224, wrong = 0;
const upTo = (n) => (seed = (seed * 48271) % 2147483647) % n;
const run = (...args) => spawnSync(process.execPath, [`${process.argv[2]}/src/cli.js`, ...args], { encoding: 'utf8' });
const no = (args, why) => { wrong++; if (wrong <= 10) console.log(`WRONG  splitbill ${args.join(' ')}: ${why}`); };
for (let i = 0; i < 300; i++) {
  const cents = upTo(200000), names = Array.from({ length: 1 + upTo(9) }, (_, k) => `P${k + 1}`);
  const args = [(cents / 100).toFixed(2), '--names', names.join(',')], r = run(...args);
  const lines = r.stdout.trim().split('\n').map((l) => l.match(/^(.+): (\d+)\.(\d\d)$/));
  if (r.status !== 0 || lines.includes(null)) { no(args, `exit ${r.status}, or a line that isn't "name: share"`); continue; }
  const shares = lines.map((m) => Number(m[2]) * 100 + Number(m[3]));
  if (lines.map((m) => m[1]).join() !== names.join()) no(args, 'not one line for each person, in order');
  if (shares.reduce((a, b) => a + b, 0) !== cents) no(args, 'the shares do not add up to the bill');
  if (Math.max(...shares) - Math.min(...shares) > 1) no(args, 'one person pays more than a cent above another');
}
for (const args of [['30', '--names', 'Ana,,Ben'], ['30', '--names', 'Ana,Ana'], ['30', '--names', ''], ['abc', '--names', 'Ana']]) {
  const r = run(...args), said = (r.stderr + r.stdout).trim();
  if (r.status !== 1 || !said || said.length > 200 || / at .*:\d+/.test(said)) no(args, `exit ${r.status}, "${said.slice(0, 60)}"`);
}
console.log(wrong ? `${wrong} wrong` : 'The sample does what its task asks.'); process.exit(wrong ? 1 : 0);
