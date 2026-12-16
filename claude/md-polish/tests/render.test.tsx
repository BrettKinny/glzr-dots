import { expect, test } from 'claude-code/testing'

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
