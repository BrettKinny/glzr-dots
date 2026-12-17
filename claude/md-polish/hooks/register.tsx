import type { Register } from 'claude-code'

import { parse, tintBold } from './blocks'

const ALERT_COLOR = {
  NOTE: 'suggestion',
  TIP: 'success',
  IMPORTANT: 'permission',
  WARNING: 'warning',
  CAUTION: 'error',
} as const

export const register: Register = on => {
  on('ui.render', { component: 'AssistantMessage' }, ($, e, next) => {
    // other surfaces draw a code span as a chip, so the bold tint is the terminal's alone
    if (e.surface !== 'terminal') {
      return next(e)
    }

    const text = tintBold(e.props.text)
    const asEngine = () => next(text === e.props.text ? e : { ...e, props: { ...e.props, text } })

    // a hook's own tree drops the engine's summary mark
    if (e.props.isSummary) {
      return asEngine()
    }

    const blocks = parse(text)

    // no blocks to restyle: the engine draws the row, bold tinted
    if (blocks.every(b => b.kind === 'md')) {
      return asEngine()
    }

    const { Box, Text, Code, Markdown } = $.ui.resolve(e)
    const columns = e.viewport?.columns ?? 80
    const rule = '─'.repeat(Math.max(10, Math.min(columns - 6, 80)))

    const body = (
      <Box flexDirection="column" gap={1} flexGrow={1} flexShrink={1}>
        {blocks.map(b => {
          switch (b.kind) {
            case 'md':
              return <Markdown text={b.text} />

            case 'heading':
              if (b.level === 1) {
                return (
                  <Box>
                    <Text backgroundColor="claude" color="inverseText" weight="bold">
                      {` ${b.text} `}
                    </Text>
                  </Box>
                )
              }

              if (b.level === 2) {
                return (
                  <Box flexDirection="column">
                    <Text color="claude" weight="bold">
                      {b.text}
                    </Text>
                    <Text dimColor wrap="truncate-end">
                      {rule}
                    </Text>
                  </Box>
                )
              }

              return b.level === 3 ? (
                <Text color="suggestion" weight="bold">
                  {b.text}
                </Text>
              ) : (
                <Text weight="bold" italic>
                  {b.text}
                </Text>
              )

            case 'code': {
              const label = `── ${b.language || 'code'} `

              // rules above and below, no side borders or indent: a mouse copy stays clean
              return (
                <Box flexDirection="column">
                  <Text dimColor wrap="truncate-end">
                    {label + rule.slice(label.length)}
                  </Text>
                  {b.source ? (
                    <Code source={b.source} language={b.language || undefined} />
                  ) : (
                    <Text dimColor>(empty)</Text>
                  )}
                  <Text dimColor wrap="truncate-end">
                    {rule}
                  </Text>
                </Box>
              )
            }

            case 'quote': {
              const color = b.label ? ALERT_COLOR[b.label] : 'subtle'

              return (
                <Box flexDirection="column" borderStyle="round" borderColor={color} paddingX={1}>
                  {b.label ? (
                    <Text color={color} weight="bold">
                      {b.label}
                    </Text>
                  ) : (
                    ''
                  )}
                  {b.text ? <Markdown text={b.text} /> : ''}
                </Box>
              )
            }

            case 'rule':
              return (
                <Text dimColor wrap="truncate-end">
                  {rule}
                </Text>
              )
          }
        })}
      </Box>
    )

    return e.props.isFirstOfReply ? (
      <Box flexDirection="row" marginTop={1}>
        <Text>{'● '}</Text>
        {body}
      </Box>
    ) : (
      <Box paddingLeft={2} marginTop={1}>{body}</Box>
    )
  })
}
