---@module 'luassert'

local util = require('tests.util')

describe('Codex preset', function()
    local records = {
        'Top',
        '',
        '| Owner | Component | Priority | Deadline | Resolution |',
        '| --- | --- | --- | --- | --- |',
        '| Eva | Markdown renderer | High | Friday | Keep the original buffer editable. |',
        '| Leo | Agent review | Low | Monday | Preserve all review threads. |',
        '',
        'End',
    }

    before_each(function()
        vim.o.wrap = true
        vim.o.number = false
        vim.o.signcolumn = 'no'
    end)

    it('renders typography in the original buffer', function()
        vim.o.columns = 80
        local source = {
            'Top',
            '',
            '## Review checklist',
            '',
            '- **Ready** for `main`',
            '- Read the [guide](https://example.com)',
            '',
            '> Keep the original buffer editable.',
            '',
            '```lua',
            'local answer = 42',
            '```',
            '',
            '- [x] Finished',
            '- [ ] Pending',
            '',
            '---',
            '',
            'End',
        }
        util.setup.text(source, { preset = 'codex' })
        assert.same({}, require('render-markdown.state').validate())
        util.assert_screen({
            'Top',
            '',
            '## Review checklist',
            '',
            '• Ready for main',
            '• Read the guide',
            '',
            '> Keep the original buffer editable.',
            '',
            '  local answer = 42',
            '',
            '☑ Finished',
            '☐ Pending',
            '',
            '———',
            '',
            'End',
        })
        assert.same(source, vim.api.nvim_buf_get_lines(0, 0, -1, false))
    end)

    it('keeps compact identifiers and wraps prose', function()
        vim.o.columns = 32
        util.setup.text({
            'Top',
            '',
            '| ID | Change | Status |',
            '| --- | --- | --- |',
            '| UI-42 | Keep short identifiers intact while the description wraps | Ready |',
            '| UI-97 | Restore focus | Open |',
            '',
            'End',
        }, { preset = 'codex' })
        util.assert_screen({
            'Top',
            '',
            ' ID       Change         Status',
            '━━━━━━━  ━━━━━━━━━━━━━  ━━━━━━━━',
            ' UI-42    Keep short     Ready',
            '          identifiers',
            '          intact',
            '          while the',
            '          description',
            '          wraps',
            '───────  ─────────────  ────────',
            ' UI-97    Restore        Open',
            '          focus',
            '',
            'End',
        })
    end)

    it(
        'aligns labeled values and reveals the original row for editing',
        function()
            vim.o.columns = 50
            util.setup.text(
                records,
                { preset = 'codex', anti_conceal = { enabled = true } }
            )
            util.assert_screen({
                'Top',
                '',
                ' Owner       Eva',
                ' Component   Markdown renderer',
                ' Priority    High',
                ' Deadline    Friday',
                ' Resolution  Keep the original buffer editable.',
                ('─'):rep(50),
                ' Owner       Leo',
                ' Component   Agent review',
                ' Priority    Low',
                ' Deadline    Monday',
                ' Resolution  Preserve all review threads.',
                '',
                'End',
            })
            util.set_row(5)
            assert.same(records[5], vim.api.nvim_get_current_line())
            assert.same('| Eva |', util.actual_screen()[3]:sub(1, 7))
            vim.cmd('normal! 2lrQ')
            assert.same('| Qva |', vim.api.nvim_get_current_line():sub(1, 7))
        end
    )

    it('stacks labels above their values in narrow splits', function()
        vim.o.columns = 36
        util.setup.text(records, { preset = 'codex' })
        local screen = util.actual_screen()
        assert.same(' Owner', screen[3])
        assert.same('  Eva', screen[4])
        assert.same('  Keep the original buffer editable.', screen[12])
        assert.same(('─'):rep(36), screen[13])
        assert.same(records, vim.api.nvim_buf_get_lines(0, 0, -1, false))
    end)
end)
