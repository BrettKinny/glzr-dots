export type AlertLabel = 'NOTE' | 'TIP' | 'IMPORTANT' | 'WARNING' | 'CAUTION'

export type Block =
  | { kind: 'md'; text: string }
  | { kind: 'heading'; level: number; text: string }
  | { kind: 'code'; language: string; source: string }
  | { kind: 'quote'; label: AlertLabel | null; text: string }
  | { kind: 'rule' }

// column 0 only: anything indented belongs to a list and stays with the engine's renderer
const FENCE = /^(`{3,}|~{3,})[ \t]*([^\s`]*)/
const NESTED_FENCE = /^[ \t]+(`{3,}|~{3,})/
const HEADING = /^(#{1,6})[ \t]+(.+?)(?:[ \t]+#+)?[ \t]*$/
const RULE = /^([-*_])(?:[ \t]*\1){2,}[ \t]*$/
const QUOTE = /^>[ \t]?(.*)$/
const ALERT = /^\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\][ \t]*$/i

// Text, Code and Markdown refuse control characters other than tab and newline
const clean = (text: string) =>
  text.replace(/\r\n?/g, '\n').replace(/[\u0000-\u0008\u000b-\u001f\u007f-\u009f]/g, '')

const plain = (text: string) =>
  text
    .replace(/\[([^\]]+)\]\([^)]*\)/g, '$1')
    .replace(/\*\*|`/g, '')
    .replace(/\t/g, ' ')

const closes = (marker: string, indented: boolean) =>
  new RegExp(`^${indented ? '[ \\t]*' : ''}${marker[0]}{${marker.length},}[ \\t\\r]*$`)

// a code span is matched first so bold marks either side of one are never paired up;
// bold holding a link, an escape or nested emphasis is left alone: a code span would show it raw
const BOLD = /(`+)[^`\n]*\1|\*\*([^\s*`[\]\\](?:[^*`[\]\\\n]*[^\s*`[\]\\])?)\*\*/g

// the engine has no colour for bold, but draws a code span inside bold as bold + the code colour
export const tintBold = (md: string): string => {
  let fence: RegExp | null = null

  return md
    .split('\n')
    .map(line => {
      if (fence) {
        if (fence.test(line)) {
          fence = null
        }

        return line
      }

      const open = /^[ \t]*(`{3,}|~{3,})/.exec(line)

      if (open) {
        fence = closes(open[1] ?? '```', true)

        return line
      }

      return line.replace(BOLD, (match, _ticks, inner?: string) =>
        inner === undefined ? match : `**\`${inner}\`**`,
      )
    })
    .join('\n')
}

export const parse = (raw: string): Block[] => {
  const lines = clean(raw).split('\n')
  const blocks: Block[] = []
  let md: string[] = []

  const flush = () => {
    const text = md.join('\n').replace(/^(?:[ \t]*\n)+|(?:\n[ \t]*)+$/g, '')

    if (text.trim()) {
      blocks.push({ kind: 'md', text })
    }

    md = []
  }

  let i = 0

  while (i < lines.length) {
    const line = lines[i] ?? ''
    const fence = FENCE.exec(line)

    if (fence) {
      const close = closes(fence[1] ?? '```', false)
      const source: string[] = []
      i += 1

      while (i < lines.length && !close.test(lines[i] ?? '')) {
        source.push(lines[i] ?? '')
        i += 1
      }

      i += 1
      flush()
      blocks.push({
        kind: 'code',
        language: (fence[2] ?? '').toLowerCase(),
        source: source.join('\n'),
      })
      continue
    }

    const nested = NESTED_FENCE.exec(line)

    if (nested) {
      // carried whole, so a `# comment` inside it is never read as a heading
      const close = closes(nested[1] ?? '```', true)
      md.push(line)
      i += 1

      while (i < lines.length && !close.test(lines[i] ?? '')) {
        md.push(lines[i] ?? '')
        i += 1
      }

      if (i < lines.length) {
        md.push(lines[i] ?? '')
        i += 1
      }

      continue
    }

    const heading = HEADING.exec(line)

    if (heading) {
      flush()
      blocks.push({
        kind: 'heading',
        level: (heading[1] ?? '#').length,
        text: plain(heading[2] ?? ''),
      })
      i += 1
      continue
    }

    // straight under a text line `---` is a setext heading, the engine's to draw
    if (RULE.test(line) && (md.at(-1) ?? '').trim() === '') {
      flush()
      blocks.push({ kind: 'rule' })
      i += 1
      continue
    }

    if (QUOTE.test(line)) {
      const inner: string[] = []

      while (i < lines.length) {
        const quoted = QUOTE.exec(lines[i] ?? '')

        if (!quoted) {
          break
        }

        inner.push(quoted[1] ?? '')
        i += 1
      }

      const alert = ALERT.exec(inner[0] ?? '')

      if (alert) {
        inner.shift()
      }

      flush()
      blocks.push({
        kind: 'quote',
        label: alert ? ((alert[1] ?? '').toUpperCase() as AlertLabel) : null,
        text: inner.join('\n').trim(),
      })
      continue
    }

    md.push(line)
    i += 1
  }

  flush()

  return blocks
}
