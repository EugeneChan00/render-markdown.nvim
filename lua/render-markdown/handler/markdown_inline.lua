local Context = require('render-markdown.request.context')
local Marks = require('render-markdown.lib.marks')
local ts = require('render-markdown.core.ts')

---@class render.md.handler.MarkdownInline: render.md.Handler
local M = {}

---@param ctx render.md.handler.Context
---@return render.md.Mark[]
function M.parse(ctx)
    -- stylua: ignore
    local query = ts.parse('markdown_inline', [[
        (code_span) @code

        ((inline) @highlight
            (#lua-match? @highlight "==[^=]+=="))

        [
            (email_autolink)
            (full_reference_link)
            (image)
            (inline_link)
            (uri_autolink)
        ] @link

        (shortcut_link) @shortcut
    ]])
    ---@type table<string, render.md.Render>
    local renders = {
        code = require('render-markdown.render.inline.code'),
        highlight = require('render-markdown.render.inline.highlight'),
        link = require('render-markdown.render.inline.link'),
        shortcut = require('render-markdown.render.inline.shortcut'),
    }
    local context = Context.get(ctx.buf)
    local marks = Marks.new(context, true)
    context.view:nodes(ctx.root, query, function(capture, node)
        local render = renders[capture]
        assert(render, ('unhandled inline capture: %s'):format(capture))
        render:execute(context, marks, node)
    end)
    if require('render-markdown.state').config.preset == 'codex' then
        local styles = ts.parse(
            'markdown_inline',
            [[
            (strong_emphasis) @strong
            (emphasis) @italic
            (link_text) @link
        ]]
        )
        context.view:nodes(ctx.root, styles, function(capture, node)
            local link = capture == 'link'
            local config = link and context.config.link or context.config
            if config.enabled then
                marks:over(config, true, node, {
                    hl_group = link and 'RenderMarkdownCodexLink'
                        or 'RenderMarkdownCodexEmphasis',
                    priority = link and 160 or 130,
                })
            end
        end)
    end
    return marks:get()
end

return M
