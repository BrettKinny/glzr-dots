import { expect, test } from 'claude-code/testing'

import { tintBold } from '../hooks/blocks'

const SAMPLE = [
  '# Title',
  '',
  'Intro paragraph with **bold**.',
  '',
  '## Section `two`',
  '',
  '- item',
  '  ```sh',
  '  # not a heading',
  '  ```',
  '',
  '```ts',
  'const x = 1',
  '```',
  '',
  '> [!WARNING]',
  '> Careful here.',
  '',
  '---',
  '',
  '### Sub',
].join('\n')

const row = (text: string) =>
  ({
    plugin: 'md-polish',
    surface: 'terminal',
    component: 'AssistantMessage',
    requestId: 'm1',
    props: { text, isFirstOfReply: true },
  }) as const

test('a structured reply is drawn block by block', async $ => {
  const ui = await $.ui.mount(row(SAMPLE))

  expect((await ui.find({ type: 'Text', text: /Title/ }))?.text).toBe(' Title ')
  expect((await ui.find({ type: 'Text', text: /Section/ }))?.text).toBe('Section two')
  expect(await ui.find({ type: 'Text', text: /^WARNING$/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /^── ts / })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /^Sub$/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /not a heading/ })).toBeUndefined()
  await ui.unmount()
})

test('a plain reply is left to the engine', async ($, on) => {
  on('ui.render', ($, e) => {
    const { Text } = $.ui.resolve(e)

    return <Text>engine</Text>
  })

  const ui = await $.ui.mount(row('Just a sentence.\n\n- and a list'))

  expect((await ui.find({ type: 'Text' }))?.text).toBe('engine')
  await ui.unmount()
})

test('bold is handed to the engine as bold code', async ($, on) => {
  on('ui.render', ($, e) => {
    const { Text } = $.ui.resolve(e)

    return <Text>{e.component === 'AssistantMessage' ? e.props.text : ''}</Text>
  })

  const ui = await $.ui.mount(row('A **key point** here.'))

  expect((await ui.find({ type: 'Text' }))?.text).toBe('A **`key point`** here.')
  await ui.unmount()
})

test('bold is tinted only where a code span reads the same', () => {
  expect(tintBold('**Bold** and **`code`** more **x**')).toBe(
    '**`Bold`** and **`code`** more **`x`**',
  )
  expect(tintBold('`a ** b` then **c**')).toBe('`a ** b` then **`c`**')
  expect(tintBold('**[link](u)** **a *b* c** 2 ** 3 ** 4')).toBe(
    '**[link](u)** **a *b* c** 2 ** 3 ** 4',
  )
  expect(tintBold('- item\n  ```sh\n  echo **x**\n  ```\n**y**')).toBe(
    '- item\n  ```sh\n  echo **x**\n  ```\n**`y`**',
  )
})
