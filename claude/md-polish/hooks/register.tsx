import type { Register } from 'claude-code'

import { parse } from './blocks'

const ALERT_COLOR = {
  NOTE: 'suggestion',
  TIP: 'success',
  IMPORTANT: 'permission',
  WARNING: 'warning',
  CAUTION: 'error',
} as const

// keep in step with maxProseWidth in settings.json: the engine's cap doesn't reach a hook's own tree
const PROSE_WIDTH = 100

export const register: Register = on => {
  on('ui.render', { component: 'AssistantMessage' }, ($, e, next) => {
    // a hook's own tree drops the engine's summary mark
    if (e.surface !== 'terminal' || e.props.isSummary) {
      return next(e)
    }

    const blocks = parse(e.props.text)

    // nothing to restyle: leave the row exactly as the engine draws it
    if (blocks.every(b => b.kind === 'md')) {
      return next(e)
    }

    const { Box, Text, Code, Markdown, Button } = $.ui.resolve(e)
    const columns = e.viewport?.columns ?? 80
    const rule = '─'.repeat(Math.max(10, Math.min(columns - 6, 80)))
    const prose = Math.max(20, Math.min(columns - 4, PROSE_WIDTH))

    const body = (
      <Box flexDirection="column" gap={1} flexGrow={1} flexShrink={1}>
        {blocks.map((b, i) => {
          switch (b.kind) {
            case 'md':
              // tables keep the full width, as the engine's own cap leaves them
              return /^[ \t]*\|/m.test(b.text) ? (
                <Markdown text={b.text} />
              ) : (
                <Box width={prose}>
                  <Markdown text={b.text} />
                </Box>
              )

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
                <Text color="cyan" weight="bold">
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

              // a mouse copy picks up the side borders, so the button copies the source text
              return (
                <Box width={prose}>
                  <Box
                    flexDirection="column"
                    borderStyle="round"
                    borderColor={color}
                    paddingX={1}
                    width={prose}
                  >
                    {b.label ? (
                      <Text color={color} weight="bold">
                        {b.label}
                      </Text>
                    ) : (
                      ''
                    )}
                    {b.text ? <Markdown text={b.text} /> : ''}
                  </Box>
                  {b.text ? (
                    <Box position="absolute" top={0} right={2}>
                      <Button
                        key={`copy:${i}`}
                        plain
                        dimColor
                        onPress={async press => {
                          const { isCopied } = await $.ui.copy({
                            text: b.text,
                            surface: press.surface,
                          })
                          $.ui.toast(isCopied ? 'Copied' : 'Copy failed')
                        }}
                      >
                        {' copy '}
                      </Button>
                    </Box>
                  ) : (
                    ''
                  )}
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
