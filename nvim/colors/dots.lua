-- Black, white and one red, the same as the terminal. Colors chosen in the Settings window count here, too.
vim.cmd.highlight("clear")
vim.g.colors_name = "dots"

local c = { background = "#000000", foreground = "#f4f4f2", cursor = "#f2383c" }
local chosen = io.open((vim.env.XDG_CONFIG_HOME or vim.env.HOME .. "/.config") .. "/desktop/kitty-colors.conf")
if chosen then
    for line in chosen:lines() do
        local name, color = line:match("^(%w+)%s+(#%x%x%x%x%x%x)")
        if name and c[name] then c[name] = color end
    end
    chosen:close()
end
local ground, ink, red = c.background, c.foreground, c.cursor
local function mix(part, from, to)
    from, to = tonumber((from or ground):sub(2), 16), tonumber((to or ink):sub(2), 16)
    local out = 0
    for _, shift in ipairs({ 16, 8, 0 }) do
        local a, b = bit.band(bit.rshift(from, shift), 255), bit.band(bit.rshift(to, shift), 255)
        out = out + bit.lshift(math.floor(a + (b - a) * part + .5), shift)
    end
    return ("#%06x"):format(out)
end
local card, raised, line, faint, soft, text = mix(.078), mix(.155), mix(.25), mix(.5), mix(.64), mix(.85)
local green, sand, blue, violet, teal = "#a9c7a5", "#dcc48e", "#9fb4cc", "#c4b1cc", "#a5c6c6"

local groups = {
    -- the window. No background, so the terminal shows through.
    Normal = { fg = ink }, NormalFloat = { fg = ink, bg = ground }, FloatBorder = { fg = line, bg = ground }, FloatTitle = { fg = ink, bg = ground, bold = true },
    Cursor = { fg = ground, bg = red }, CursorLine = { bg = card }, CursorLineNr = { fg = ink, bold = true }, LineNr = { fg = mix(.3) }, SignColumn = {}, ColorColumn = { bg = card },
    Visual = { bg = mix(.22) }, Search = { fg = ground, bg = soft }, CurSearch = { fg = ground, bg = ink }, IncSearch = { fg = ground, bg = ink }, MatchParen = { fg = red, bold = true },
    WinSeparator = { fg = raised }, Folded = { bg = card }, FoldColumn = { fg = faint }, NonText = { fg = mix(.25) }, Whitespace = { fg = mix(.2) }, SpecialKey = { fg = faint }, Directory = { fg = ink }, Title = { fg = ink, bold = true },
    Pmenu = { fg = text, bg = ground }, PmenuSel = { fg = ink, bg = raised, bold = true }, PmenuThumb = { bg = line }, PmenuSbar = { bg = ground }, PmenuBorder = { fg = line, bg = ground }, PmenuMatch = { fg = ink, bold = true },
    StatusLine = { fg = soft }, StatusLineNC = { fg = faint }, TabLine = { fg = faint }, TabLineFill = {}, TabLineSel = { fg = ink, bold = true }, WinBar = { fg = soft }, WinBarNC = { fg = faint },
    ErrorMsg = { fg = red }, WarningMsg = { fg = sand }, MoreMsg = { fg = soft }, ModeMsg = { fg = soft }, Question = { fg = ink }, QuickFixLine = { bg = raised },
    -- the lines at the top and the bottom
    BarMode = { fg = ground, bg = ink, bold = true }, BarInsert = { fg = ground, bg = red, bold = true }, BarStrong = { fg = ink, bold = true }, BarSoft = { fg = faint }, BarRed = { fg = red },
    -- code: shades first, and color only where it says something
    Comment = { fg = faint, italic = true }, Constant = { fg = sand }, String = { fg = green }, Character = { link = "String" }, Number = { fg = sand }, Boolean = { fg = sand },
    Identifier = { fg = text }, Function = { fg = ink, bold = true }, Statement = { fg = soft }, Keyword = { fg = soft }, Operator = { fg = soft }, PreProc = { fg = soft }, Type = { fg = blue }, Special = { fg = teal }, Delimiter = { fg = faint },
    Underlined = { underline = true }, Todo = { fg = ground, bg = sand, bold = true }, Error = { fg = red }, Added = { fg = green }, Changed = { fg = sand }, Removed = { fg = red },
    ["@variable"] = { fg = text }, ["@variable.builtin"] = { fg = violet }, ["@variable.parameter"] = { fg = text, italic = true }, ["@property"] = { fg = text }, ["@module"] = { fg = text }, ["@constructor"] = { fg = blue }, ["@string.escape"] = { fg = teal },
    ["@tag"] = { fg = blue }, ["@tag.attribute"] = { fg = text, italic = true }, ["@tag.delimiter"] = { fg = faint }, ["@attribute"] = { fg = violet }, ["@markup.heading"] = { fg = ink, bold = true }, ["@markup.strong"] = { bold = true }, ["@markup.italic"] = { italic = true },
    ["@markup.link"] = { fg = blue, underline = true }, ["@markup.raw"] = { fg = green }, ["@markup.list"] = { fg = red }, ["@markup.quote"] = { fg = soft, italic = true },
    ["@lsp.type.variable"] = {}, ["@lsp.type.property"] = {}, ["@lsp.type.comment"] = {}, ["@lsp.type.parameter"] = { link = "@variable.parameter" }, LspInlayHint = { fg = mix(.38), italic = true },
    LspReferenceText = { bg = raised }, LspReferenceRead = { bg = raised }, LspReferenceWrite = { bg = raised, underline = true }, LspSignatureActiveParameter = { fg = red, bold = true },
    -- problems and changes
    DiagnosticError = { fg = red }, DiagnosticWarn = { fg = sand }, DiagnosticInfo = { fg = blue }, DiagnosticHint = { fg = faint }, DiagnosticOk = { fg = green }, DiagnosticUnnecessary = { fg = faint },
    DiagnosticUnderlineError = { undercurl = true, sp = red }, DiagnosticUnderlineWarn = { undercurl = true, sp = sand }, DiagnosticUnderlineInfo = { undercurl = true, sp = blue }, DiagnosticUnderlineHint = { undercurl = true, sp = faint },
    DiffAdd = { bg = mix(.16, ground, green) }, DiffChange = { bg = mix(.1, ground, sand) }, DiffDelete = { fg = mix(.35, ground, red), bg = mix(.14, ground, red) }, DiffText = { bg = mix(.28, ground, sand) },
    GitSignsAdd = { fg = green }, GitSignsChange = { fg = sand }, GitSignsDelete = { fg = red }, GitSignsCurrentLineBlame = { fg = mix(.35), italic = true },
    -- plugins
    BlinkCmpLabelMatch = { fg = red, bold = true }, BlinkCmpKind = { fg = faint }, BlinkCmpGhostText = { fg = mix(.32) }, ComplHint = { fg = mix(.42) }, ComplHintMore = { fg = mix(.25) }, BlinkCmpLabelDetail = { fg = faint }, BlinkCmpMenuBorder = { link = "FloatBorder" }, BlinkCmpDocBorder = { link = "FloatBorder" },
    WhichKey = { fg = ink, bold = true }, WhichKeyDesc = { fg = soft }, WhichKeyGroup = { fg = ink }, WhichKeySeparator = { fg = line }, WhichKeyTitle = { link = "FloatTitle" },
    SnacksDashboardHeader = { fg = ink }, SnacksDashboardKey = { fg = red, bold = true }, SnacksDashboardIcon = { fg = soft }, SnacksDashboardDesc = { fg = ink }, SnacksDashboardFooter = { fg = faint }, SnacksDashboardTitle = { fg = faint }, SnacksDashboardFile = { fg = ink }, SnacksDashboardDir = { fg = faint },
    SnacksPicker = { bg = ground }, SnacksPickerList = { bg = ground }, SnacksPickerInput = { bg = ground }, SnacksPickerPreview = { bg = ground }, SnacksPickerBorder = { link = "FloatBorder" }, SnacksPickerTotals = { fg = faint }, SnacksPickerToggle = { fg = faint },
    SnacksPickerMatch = { fg = red, bold = true }, SnacksPickerDir = { fg = faint }, SnacksPickerPrompt = { fg = red }, SnacksPickerListCursorLine = { bg = raised }, SnacksPickerTree = { fg = raised }, SnacksPickerTitle = { link = "FloatTitle" },
    SnacksIndent = { fg = mix(.13) }, SnacksIndentScope = { fg = mix(.35) }, SnacksInputIcon = { fg = red }, SnacksInputBorder = { link = "FloatBorder" }, SnacksInputTitle = { link = "FloatTitle" },
    MiniTablineCurrent = { fg = ink, bold = true }, MiniTablineVisible = { fg = soft }, MiniTablineHidden = { fg = faint }, MiniTablineModifiedCurrent = { fg = red, bold = true }, MiniTablineModifiedVisible = { fg = red }, MiniTablineModifiedHidden = { fg = mix(.6, ground, red) }, MiniTablineFill = {}, MiniTablineTabpagesection = { fg = soft },
    FlashLabel = { fg = ground, bg = red, bold = true }, FlashMatch = { fg = ink, bg = raised }, FlashCurrent = { fg = ground, bg = soft }, FlashBackdrop = { fg = mix(.3) }, FlashPromptIcon = { fg = red },
    TreesitterContext = { bg = card }, TreesitterContextLineNumber = { fg = faint, bg = card }, TreesitterContextBottom = {},
    RenderMarkdownH1 = { fg = red, bold = true }, RenderMarkdownH2 = { fg = ink, bold = true }, RenderMarkdownH3 = { fg = ink, bold = true }, RenderMarkdownH4 = { fg = soft, bold = true }, RenderMarkdownH5 = { fg = soft, bold = true }, RenderMarkdownH6 = { fg = soft, bold = true },
    ["@markup.heading.1.markdown"] = { fg = ink, bold = true }, RenderMarkdownCode = { bg = card }, RenderMarkdownCodeBorder = { bg = raised }, RenderMarkdownCodeInline = { fg = green, bg = card }, RenderMarkdownBullet = { fg = red }, RenderMarkdownDash = { fg = line }, RenderMarkdownQuote = { fg = faint },
    RenderMarkdownTableHead = { fg = faint }, RenderMarkdownTableRow = { fg = line }, RenderMarkdownChecked = { fg = green }, RenderMarkdownUnchecked = { fg = soft }, RenderMarkdownLink = { fg = blue },
    GrugFarResultsMatch = { fg = red, bold = true }, GrugFarResultsMatchAdded = { fg = green, bold = true }, GrugFarResultsMatchRemoved = { fg = red, strikethrough = true }, GrugFarResultsPath = { fg = ink, bold = true }, GrugFarInputLabel = { fg = faint }, GrugFarHelpHeader = { fg = faint }, GrugFarHelpHeaderKey = { fg = ink, bold = true }, GrugFarResultsLineNr = { fg = mix(.3) }, GrugFarResultsStats = { fg = faint },
    MultiCursorCursor = { reverse = true }, MultiCursorVisual = { link = "Visual" }, NvimDapViewTab = { fg = faint }, NvimDapViewTabSelected = { fg = ink, bold = true }, DebugLine = { bg = mix(.18, ground, red) },
}
for name, group in pairs(groups) do vim.api.nvim_set_hl(0, name, group) end
-- icons
for name, color in pairs({ Azure = blue, Blue = blue, Cyan = teal, Green = green, Grey = soft, Orange = sand, Purple = violet, Red = red, Yellow = sand }) do vim.api.nvim_set_hl(0, "MiniIcons" .. name, { fg = color }) end

for i, color in ipairs({ raised, red, green, sand, blue, violet, teal, text, faint, "#ff6a6d", "#c5dcc2", "#ecdab0", "#bccbdd", "#d8cade", "#c2dada", ink }) do vim.g["terminal_color_" .. (i - 1)] = color end
