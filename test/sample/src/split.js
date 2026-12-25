// Money is in cents. Returns what each person pays.
export function split(totalCents, people) {
  const each = Math.round(totalCents / people)
  return Array(people).fill(each)
}
