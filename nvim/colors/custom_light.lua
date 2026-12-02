-- custom_light.lua
-- A low-noise light colorscheme designed for dyslexic programmers.
-- Light counterpart of custom_dark.lua: same 4-hue mapping, same rules
-- (no italics, quiet punctuation, near-fg functions).
-- (AI generated)
--
--   [background] Warm cream (#f2f0e9) instead of pure white. Bright white
--   is the main visual-stress trigger in light mode (glare, "rivers" of white
--   between words). A slightly amber-tinted, lower-luminance paper colour is
--   the recommendation of the BDA Style Guide (cream / soft pastel).
--
--   [foreground] Warm near-black (#2a2520), not #000000. Pure black on a
--   light bg gives ~18:1, which reads as harsh flicker for many dyslexic
--   readers. ~13:1 mirrors the dark variant and stays well above AAA (7:1).
--   The brown tint keeps fg in the same temperature zone as the bg.
--
--   [accents] On a light bg an accent has to be *dark* to be readable, so
--   every hue from the dark theme is kept but moved down in lightness:
--   amber turns into a golden brown, olive into a deep khaki, terra into a
--   brick-rose. All accents are ~6.2-6.5:1 vs bg and stay >= 5:1 on the
--   cursorline, diff and virtual-text tints, so colour never costs legibility.
--   Hue spacing is preserved (blue ~220, olive ~69, amber ~35, terra ~4) so
--   the darker accents stay easy to tell apart.
--
--   [blue] Shifted from steel (~200) to a slightly deeper blue (~220): a
--   200-degree hue at this darkness looks teal/green and clashes with olive.
--   Saturation is kept a bit below a "pure" UI blue so it doesn't buzz
--   against the warm cream.
--
--   [functions] "Elevated" means darker in light mode: fg_bright is a
--   deeper near-black than fg, the same subtle step as in the dark theme.
--
--   [tints] Cursorline, selection, search and diff backgrounds are soft,
--   warm-shifted pastels. They mark regions without changing text colour
--   or reducing contrast noticeably.

vim.cmd("highlight clear")
if vim.g.syntax_on then vim.cmd("syntax reset") end
vim.g.colors_name = "custom_light"
vim.o.background = "light"

local hi = function(name, opts)
  vim.api.nvim_set_hl(0, name, opts)
end

--------------------------------------------------------------------------------
-- Palette
--------------------------------------------------------------------------------
local p = {
  -- Warm cream paper family — avoids white glare and cold-tint stress
  bg        = "#f2f0e9",  -- main bg: warm cream, ~13:1 vs fg
  bg_dim    = "#ebe8df",  -- panels, popups, inactive windows: one step down from bg
  bg_subtle = "#e5e1d5",  -- cursorline / statusline: warm shade, easy to locate
  ui_dim    = "#aaa396",  -- line numbers, borders, inactive chrome (~2.2:1, like dark)
  ui_mid    = "#6d665a",  -- comments: warm mid-grey, ~5:1, readable without italic

  -- Warm near-black foreground (temperature-matched to bg)
  fg        = "#2a2520",  -- main text            ~13.3:1
  fg_bright = "#15120f",  -- functions / methods  ~16.4:1 (subtly elevated = darker)
  fg_dim    = "#5e574d",  -- params, punctuation  ~6.3:1 (clearly above comments)

  -- 4 syntax hues (same roles as dark, lowered lightness — all >6:1 vs bg)
  blue      = "#2a52a0",  -- keywords:         deep muted blue    (hue ~220°) 6.6:1
  amber     = "#7a4f14",  -- types:             golden brown       (hue  ~35°) 6.2:1
  olive     = "#505a14",  -- strings:           deep khaki-olive   (hue  ~69°) 6.6:1
  terra     = "#8f3f3a",  -- numbers/literals:  brick-rose         (hue   ~4°) 6.3:1

  -- UI accents (soft warm tints; fg stays >10:1 on all of them)
  sel_bg    = "#dbd3c0",  -- visual selection: warm sand
  search_bg = "#eedc9f",  -- search match: pale amber highlighter
  inc_bg    = "#e4c276",  -- current/incremental search: richer amber

  -- Diagnostics (error is redder & more saturated than terra to stay distinct)
  error     = "#a82c28",
  warn      = "#7f5500",
  info      = "#2a52a0",
  hint      = "#466b33",

  -- Git (signs / fg only; diff line backgrounds are defined below)
  git_add    = "#3f7a36",
  git_change = "#3f63a0",
  git_del    = "#a83c3c",
}

--------------------------------------------------------------------------------
-- Base UI
--------------------------------------------------------------------------------
hi("Normal",          { fg = p.fg,        bg = p.bg })
hi("NormalFloat",     { fg = p.fg,        bg = p.bg_dim })
hi("NormalNC",        { fg = p.fg_dim,    bg = p.bg_dim })

hi("CursorLine",      { bg = p.bg_subtle })
hi("CursorColumn",    { bg = p.bg_subtle })
hi("CursorLineNr",    { fg = p.amber,     bg = p.bg_subtle })
hi("LineNr",          { fg = p.ui_dim })
hi("SignColumn",      { fg = p.ui_dim,    bg = p.bg })
hi("ColorColumn",     { bg = p.bg_subtle })

hi("StatusLine",      { fg = p.fg,        bg = p.bg_subtle })
hi("StatusLineNC",    { fg = p.ui_mid,    bg = p.bg_dim })
hi("TabLine",         { fg = p.ui_mid,    bg = p.bg_dim })
hi("TabLineSel",      { fg = p.fg,        bg = p.bg_subtle })
hi("TabLineFill",     { bg = p.bg_dim })

hi("WinSeparator",    { fg = p.ui_dim })
hi("VertSplit",       { fg = p.ui_dim })

hi("Pmenu",           { fg = p.fg,        bg = p.bg_dim })
hi("PmenuSel",        { fg = p.fg_bright, bg = p.sel_bg })
hi("PmenuSbar",       { bg = p.bg_subtle })
hi("PmenuThumb",      { bg = p.ui_mid })

hi("Visual",          { bg = p.sel_bg })
hi("VisualNOS",       { bg = p.sel_bg })

hi("Search",          { bg = p.search_bg, fg = p.fg_bright })
hi("IncSearch",       { bg = p.inc_bg,    fg = p.fg_bright })
hi("CurSearch",       { bg = p.inc_bg,    fg = p.fg_bright })

hi("MatchParen",      { fg = p.amber,     bold = true })

hi("Folded",          { fg = p.ui_mid,    bg = p.bg_subtle })
hi("FoldColumn",      { fg = p.ui_dim,    bg = p.bg })

hi("WildMenu",        { fg = p.fg,        bg = p.sel_bg })

hi("Directory",       { fg = p.blue })
hi("Title",           { fg = p.amber,     bold = true })
hi("Question",        { fg = p.olive })
hi("MoreMsg",         { fg = p.olive })
hi("ModeMsg",         { fg = p.fg_bright })
hi("ErrorMsg",        { fg = p.error })
hi("WarningMsg",      { fg = p.warn })

hi("Cursor",          { fg = p.bg,        bg = p.fg })
hi("lCursor",         { fg = p.bg,        bg = p.fg })
hi("CursorIM",        { fg = p.bg,        bg = p.fg })

hi("NonText",         { fg = p.ui_dim })
hi("SpecialKey",      { fg = p.ui_dim })
hi("Whitespace",      { fg = p.ui_dim })
hi("EndOfBuffer",     { fg = p.ui_dim })
hi("Conceal",         { fg = p.ui_mid })

hi("QuickFixLine",    { bg = p.sel_bg })

-- Diff backgrounds: soft pastel tints so code inside a diff keeps its normal
-- syntax colours (all accents stay >= 5:1 on every tint, fg >10:1).
--   Add    = warm yellow-green (leans toward olive, not a cold mint)
--   Delete = warm rose (leans toward terra)
--   Change = near-neutral grey-blue: the line is only *marked*, quietly
--   Text   = clearly stronger blue + bold: the exact changed span within a
--            changed line is the thing the eye should land on.
-- DiffDelete filler lines ("-----") get a soft rose fg so they recede
-- instead of printing a row of near-black dashes.
hi("DiffAdd",         { bg = "#dfe8cf" })
hi("DiffChange",      { bg = "#e3e4e6" })
hi("DiffDelete",      { bg = "#f1dcd4",   fg = "#c9a49c" })
hi("DiffText",        { bg = "#cfd8ea",   bold = true })
hi("Added",           { fg = p.git_add })
hi("Changed",         { fg = p.git_change })
hi("Removed",         { fg = p.git_del })

hi("SpellBad",        { sp = p.error,     undercurl = true })
hi("SpellCap",        { sp = p.warn,      undercurl = true })
hi("SpellRare",       { sp = p.info,      undercurl = true })
hi("SpellLocal",      { sp = p.hint,      undercurl = true })

hi("FloatBorder",     { fg = p.ui_dim,    bg = p.bg_dim })
hi("FloatTitle",      { fg = p.amber,     bg = p.bg_dim, bold = true })

--------------------------------------------------------------------------------
-- Legacy / fallback syntax groups
-- Cover non-treesitter filetypes and act as fallbacks for all others.
--------------------------------------------------------------------------------
hi("Comment",         { fg = p.ui_mid })

hi("Constant",        { fg = p.terra })
hi("String",          { fg = p.olive })
hi("Character",       { fg = p.olive })
hi("Number",          { fg = p.terra })
hi("Boolean",         { fg = p.blue })
hi("Float",           { fg = p.terra })

hi("Identifier",      { fg = p.fg })
hi("Function",        { fg = p.fg_bright })

hi("Statement",       { fg = p.blue })
hi("Conditional",     { fg = p.blue })
hi("Repeat",          { fg = p.blue })
hi("Label",           { fg = p.blue })
hi("Operator",        { fg = p.fg })
hi("Keyword",         { fg = p.blue })
hi("Exception",       { fg = p.blue })

hi("PreProc",         { fg = p.amber })
hi("Include",         { fg = p.blue })
hi("Define",          { fg = p.blue })
hi("Macro",           { fg = p.amber })
hi("PreCondit",       { fg = p.blue })

hi("Type",            { fg = p.amber })
hi("StorageClass",    { fg = p.blue })
hi("Structure",       { fg = p.amber })
hi("Typedef",         { fg = p.amber })

hi("Special",         { fg = p.fg_dim })
hi("SpecialChar",     { fg = p.terra })
hi("Tag",             { fg = p.blue })
hi("Delimiter",       { fg = p.fg_dim })
hi("SpecialComment",  { fg = p.ui_mid })
hi("Debug",           { fg = p.terra })

hi("Underlined",      { underline = true })
hi("Ignore",          { fg = p.ui_dim })
hi("Error",           { fg = p.error })
hi("Todo",            { fg = p.bg,        bg = p.amber, bold = true })

--------------------------------------------------------------------------------
-- Treesitter highlight groups
-- https://github.com/nvim-treesitter/nvim-treesitter/blob/master/CONTRIBUTING.md
-- Covers: C/C++, Python, Lua, Bash, Rust, Go, JS/TS, HTML, CSS, YAML, JSON,
--         Markdown, LLVM IR, TableGen, and the general catch-all groups.
--------------------------------------------------------------------------------

-- Variables
hi("@variable",                    { fg = p.fg })
hi("@variable.builtin",            { fg = p.blue })       -- self, this, __name__
hi("@variable.parameter",          { fg = p.fg })
hi("@variable.parameter.builtin",  { fg = p.blue })       -- *args, **kwargs
hi("@variable.member",             { fg = p.fg })         -- struct fields / members
                                                           -- plain fg: member chains
                                                           -- are already visually noisy

-- Constants
hi("@constant",                    { fg = p.terra })
hi("@constant.builtin",            { fg = p.terra })      -- None, True, NULL, nil
hi("@constant.macro",              { fg = p.amber })      -- #define'd constants

-- Namespaces / modules
hi("@module",                      { fg = p.fg_dim })     -- std::, llvm::, os.
hi("@module.builtin",              { fg = p.fg_dim })

-- Labels
hi("@label",                       { fg = p.blue })

-- Strings
hi("@string",                      { fg = p.olive })
hi("@string.documentation",        { fg = p.olive })
hi("@string.regexp",               { fg = p.terra })
hi("@string.escape",               { fg = p.terra })
hi("@string.special",              { fg = p.terra })
hi("@string.special.symbol",       { fg = p.amber })      -- Ruby/Elixir symbols
hi("@string.special.path",         { fg = p.olive })
hi("@string.special.url",          { fg = p.olive,     underline = true })

-- Characters
hi("@character",                   { fg = p.olive })
hi("@character.special",           { fg = p.terra })

-- Numbers / booleans
hi("@number",                      { fg = p.terra })
hi("@number.float",                { fg = p.terra })
hi("@boolean",                     { fg = p.blue })

-- Types
hi("@type",                        { fg = p.amber })
hi("@type.builtin",                { fg = p.amber })      -- int, bool, void, str
hi("@type.definition",             { fg = p.amber })      -- typedef / type alias
hi("@type.qualifier",              { fg = p.blue })       -- const, volatile, mut

-- Attributes / annotations
hi("@attribute",                   { fg = p.amber })      -- [[nodiscard]], @decorator
hi("@attribute.builtin",           { fg = p.amber })

-- Functions
-- Near-foreground by design: LLVM/C++ member chains like
--   inst->getParent()->getModule()->getContext()
-- become very hard to parse if every method name carries a loud accent colour.
-- fg_bright is just bright enough to be distinct without dominating.
hi("@function",                    { fg = p.fg_bright })
hi("@function.builtin",            { fg = p.fg_bright })
hi("@function.call",               { fg = p.fg_bright })
hi("@function.macro",              { fg = p.amber })      -- macros look like types
hi("@function.method",             { fg = p.fg_bright })
hi("@function.method.call",        { fg = p.fg_bright })

hi("@constructor",                 { fg = p.amber })      -- Type(...) / Type{}

-- Keywords — unified blue: structural, not data
hi("@keyword",                     { fg = p.blue })
hi("@keyword.coroutine",           { fg = p.blue })       -- async, await, yield
hi("@keyword.function",            { fg = p.blue })       -- fn, func, def, fun
hi("@keyword.operator",            { fg = p.blue })       -- sizeof, alignof, and, or
hi("@keyword.import",              { fg = p.blue })       -- #include, import, use
hi("@keyword.type",                { fg = p.blue })       -- struct, class, enum
hi("@keyword.modifier",            { fg = p.blue })       -- const, static, pub, extern
hi("@keyword.repeat",              { fg = p.blue })       -- for, while, do, loop
hi("@keyword.return",              { fg = p.blue })
hi("@keyword.exception",           { fg = p.blue })       -- try, catch, throw, raise
hi("@keyword.conditional",         { fg = p.blue })
hi("@keyword.conditional.ternary", { fg = p.fg })         -- ? : treated as operator
hi("@keyword.directive",           { fg = p.amber })      -- preprocessor directives
hi("@keyword.directive.define",    { fg = p.amber })

-- Comments — no italic (BDA / Rello & Bigham: italic increases decoding effort)
hi("@comment",                     { fg = p.ui_mid })
hi("@comment.documentation",       { fg = p.ui_mid })
hi("@comment.note",                { fg = p.info,      bold = true })
hi("@comment.warning",             { fg = p.warn,      bold = true })
hi("@comment.error",               { fg = p.error,     bold = true })
hi("@comment.todo",                { fg = p.amber,     bold = true })

-- Operators & punctuation
-- Intentionally quiet. In C++ especially, ->, ::, *, & everywhere is already
-- heavy; colouring them adds noise without aiding comprehension.
hi("@operator",                    { fg = p.fg })
hi("@punctuation.bracket",         { fg = p.fg_dim })
hi("@punctuation.delimiter",       { fg = p.fg_dim })
hi("@punctuation.special",         { fg = p.fg_dim })     -- string interpolation #{}

-- Markup (Markdown, HTML, etc.)
hi("@markup.heading",              { fg = p.amber,     bold = true })
hi("@markup.heading.1",            { fg = p.amber,     bold = true })
hi("@markup.heading.2",            { fg = p.amber,     bold = true })
hi("@markup.heading.3",            { fg = p.blue,      bold = true })
hi("@markup.heading.4",            { fg = p.blue })
hi("@markup.heading.5",            { fg = p.fg_bright })
hi("@markup.heading.6",            { fg = p.fg_dim })
hi("@markup.raw",                  { fg = p.olive })    -- inline code
hi("@markup.raw.block",            { fg = p.fg })       -- fenced code block
hi("@markup.link",                 { fg = p.blue,      underline = true })
hi("@markup.link.label",           { fg = p.blue })
hi("@markup.link.url",             { fg = p.olive,     underline = true })
hi("@markup.strong",               { bold = true })
hi("@markup.italic",               { })                 -- italic in source; no visual italic
hi("@markup.strikethrough",        { strikethrough = true })
hi("@markup.underline",            { underline = true })
hi("@markup.quote",                { fg = p.fg_dim })
hi("@markup.list",                 { fg = p.blue })
hi("@markup.list.checked",         { fg = p.olive })
hi("@markup.list.unchecked",       { fg = p.ui_mid })

-- Tags (HTML / JSX / XML)
hi("@tag",                         { fg = p.blue })
hi("@tag.builtin",                 { fg = p.blue })
hi("@tag.attribute",               { fg = p.amber })
hi("@tag.delimiter",               { fg = p.fg_dim })

-- Diff
hi("@diff.plus",                   { fg = p.git_add })
hi("@diff.minus",                  { fg = p.git_del })
hi("@diff.delta",                  { fg = p.git_change })

--------------------------------------------------------------------------------
-- LSP semantic tokens (clangd, pyright, rust-analyzer, etc.)
--------------------------------------------------------------------------------
hi("@lsp.type.class",              { fg = p.amber })
hi("@lsp.type.struct",             { fg = p.amber })
hi("@lsp.type.enum",               { fg = p.amber })
hi("@lsp.type.enumMember",         { fg = p.terra })
hi("@lsp.type.interface",          { fg = p.amber })
hi("@lsp.type.type",               { fg = p.amber })
hi("@lsp.type.typeAlias",          { fg = p.amber })
hi("@lsp.type.typeParameter",      { fg = p.amber })
hi("@lsp.type.namespace",          { fg = p.fg_dim })
hi("@lsp.type.parameter",          { fg = p.fg })
hi("@lsp.type.variable",           { fg = p.fg })
hi("@lsp.type.property",           { fg = p.fg })
hi("@lsp.type.function",           { fg = p.fg_bright })
hi("@lsp.type.method",             { fg = p.fg_bright })
hi("@lsp.type.macro",              { fg = p.amber })
hi("@lsp.type.keyword",            { fg = p.blue })
hi("@lsp.type.comment",            { fg = p.ui_mid })
hi("@lsp.type.string",             { fg = p.olive })
hi("@lsp.type.number",             { fg = p.terra })
hi("@lsp.type.boolean",            { fg = p.blue })
hi("@lsp.type.operator",           { fg = p.fg })
hi("@lsp.type.decorator",          { fg = p.amber })    -- Python decorators
hi("@lsp.mod.readonly",            { })                 -- no bold for all const vars
hi("@lsp.mod.static",              { })                 -- no italic: not helpful for dyslexia
hi("@lsp.mod.deprecated",          { strikethrough = true })
hi("@lsp.mod.defaultLibrary",      { fg = p.fg_bright })
-- `auto` / `decltype(auto)`: clangd reports these as the deduced type with the
-- `deduced` modifier. typemod groups (priority 127) beat @lsp.mod.* (126), so
-- this keeps `auto` amber like Tree-sitter's @type.builtin.
hi("@lsp.typemod.type.deduced",    { fg = p.amber })
hi("@lsp.typemod.class.deduced",   { fg = p.amber })
hi("@lsp.typemod.struct.deduced",  { fg = p.amber })
hi("@lsp.typemod.enum.deduced",    { fg = p.amber })

--------------------------------------------------------------------------------
-- LSP Diagnostics
--------------------------------------------------------------------------------
hi("DiagnosticError",              { fg = p.error })
hi("DiagnosticWarn",               { fg = p.warn })
hi("DiagnosticInfo",               { fg = p.info })
hi("DiagnosticHint",               { fg = p.hint })
hi("DiagnosticVirtualTextError",   { fg = p.error,     bg = "#f1dedb" })
hi("DiagnosticVirtualTextWarn",    { fg = p.warn,      bg = "#f0e6cf" })
hi("DiagnosticVirtualTextInfo",    { fg = p.info,      bg = "#e1e5ec" })
hi("DiagnosticVirtualTextHint",    { fg = p.hint,      bg = "#e1e9da" })
hi("DiagnosticUnderlineError",     { sp = p.error,     undercurl = true })
hi("DiagnosticUnderlineWarn",      { sp = p.warn,      undercurl = true })
hi("DiagnosticUnderlineInfo",      { sp = p.info,      undercurl = true })
hi("DiagnosticUnderlineHint",      { sp = p.hint,      undercurl = true })

hi("LspReferenceText",             { bg = p.bg_subtle })
hi("LspReferenceRead",             { bg = p.bg_subtle })
hi("LspReferenceWrite",            { bg = p.bg_subtle, bold = true })
hi("LspSignatureActiveParameter",  { fg = p.amber,     bold = true })
hi("LspInlayHint",                 { fg = p.ui_mid,    bg = p.bg_dim })

--------------------------------------------------------------------------------
-- Gitsigns
--------------------------------------------------------------------------------
hi("GitSignsAdd",                  { fg = p.git_add })
hi("GitSignsChange",               { fg = p.git_change })
hi("GitSignsDelete",               { fg = p.git_del })
hi("GitSignsAddNr",                { fg = p.git_add })
hi("GitSignsChangeNr",             { fg = p.git_change })
hi("GitSignsDeleteNr",             { fg = p.git_del })

--------------------------------------------------------------------------------
-- Telescope
--------------------------------------------------------------------------------
hi("TelescopeNormal",              { fg = p.fg,        bg = p.bg_dim })
hi("TelescopeBorder",              { fg = p.ui_dim,    bg = p.bg_dim })
hi("TelescopePromptNormal",        { fg = p.fg,        bg = p.bg_subtle })
hi("TelescopePromptBorder",        { fg = p.ui_dim,    bg = p.bg_subtle })
hi("TelescopePromptTitle",         { fg = p.amber,     bold = true })
hi("TelescopePreviewTitle",        { fg = p.blue,      bold = true })
hi("TelescopeResultsTitle",        { fg = p.ui_mid })
hi("TelescopeSelection",           { bg = p.sel_bg })
hi("TelescopeSelectionCaret",      { fg = p.amber,     bg = p.sel_bg })
hi("TelescopeMatching",            { fg = p.amber,     bold = true })

--------------------------------------------------------------------------------
-- nvim-cmp
--------------------------------------------------------------------------------
hi("CmpItemAbbr",                  { fg = p.fg })
hi("CmpItemAbbrMatch",             { fg = p.amber,     bold = true })
hi("CmpItemAbbrMatchFuzzy",        { fg = p.amber })
hi("CmpItemAbbrDeprecated",        { fg = p.fg_dim,    strikethrough = true })
hi("CmpItemKind",                  { fg = p.ui_mid })
hi("CmpItemMenu",                  { fg = p.fg_dim })
hi("CmpItemKindFunction",          { fg = p.fg_bright })
hi("CmpItemKindMethod",            { fg = p.fg_bright })
hi("CmpItemKindConstructor",       { fg = p.amber })
hi("CmpItemKindClass",             { fg = p.amber })
hi("CmpItemKindStruct",            { fg = p.amber })
hi("CmpItemKindEnum",              { fg = p.amber })
hi("CmpItemKindInterface",         { fg = p.amber })
hi("CmpItemKindTypeParameter",     { fg = p.amber })
hi("CmpItemKindKeyword",           { fg = p.blue })
hi("CmpItemKindVariable",          { fg = p.fg })
hi("CmpItemKindField",             { fg = p.fg })
hi("CmpItemKindProperty",          { fg = p.fg })
hi("CmpItemKindEnumMember",        { fg = p.terra })
hi("CmpItemKindConstant",          { fg = p.terra })
hi("CmpItemKindModule",            { fg = p.fg_dim })
hi("CmpItemKindSnippet",           { fg = p.olive })
hi("CmpItemKindText",              { fg = p.fg_dim })
hi("CmpItemKindFile",              { fg = p.blue })
hi("CmpItemKindFolder",            { fg = p.blue })
hi("CmpItemKindColor",             { fg = p.terra })
hi("CmpItemKindReference",         { fg = p.fg })
hi("CmpItemKindOperator",          { fg = p.fg })
hi("CmpItemKindUnit",              { fg = p.terra })
hi("CmpItemKindValue",             { fg = p.terra })
hi("CmpItemKindEvent",             { fg = p.blue })

--------------------------------------------------------------------------------
-- Treesitter context
--------------------------------------------------------------------------------
hi("TreesitterContext",            { bg = p.bg_dim })
hi("TreesitterContextBottom",      { underline = true, sp = p.ui_dim })
hi("TreesitterContextLineNumber",  { fg = p.ui_mid,    bg = p.bg_dim })
hi("TreesitterContextLineNumberBottom", { underline = true, sp = p.ui_dim })

--------------------------------------------------------------------------------
-- nvim-tree
--------------------------------------------------------------------------------
hi("NvimTreeNormal",               { fg = p.fg,        bg = p.bg_dim })
hi("NvimTreeNormalNC",             { fg = p.fg_dim,    bg = p.bg_dim })
hi("NvimTreeRootFolder",           { fg = p.amber,     bold = true })
hi("NvimTreeFolderIcon",           { fg = p.blue })
hi("NvimTreeFolderName",           { fg = p.blue })
hi("NvimTreeOpenedFolderName",     { fg = p.blue,      bold = true })
hi("NvimTreeEmptyFolderName",      { fg = p.ui_mid })
hi("NvimTreeIndentMarker",         { fg = p.ui_dim })
hi("NvimTreeGitDirty",             { fg = p.git_change })
hi("NvimTreeGitStaged",            { fg = p.git_add })
hi("NvimTreeGitDeleted",           { fg = p.git_del })
hi("NvimTreeGitNew",               { fg = p.git_add })
hi("NvimTreeSpecialFile",          { fg = p.amber,     underline = true })
hi("NvimTreeImageFile",            { fg = p.terra })
hi("NvimTreeSymlink",              { fg = p.olive })
hi("NvimTreeExecFile",             { fg = p.olive,     bold = true })

--------------------------------------------------------------------------------
-- Diffview
--------------------------------------------------------------------------------
hi("DiffviewFilePanelTitle",       { fg = p.amber,     bold = true })
hi("DiffviewFilePanelCounter",     { fg = p.terra })
hi("DiffviewFilePanelFileName",    { fg = p.fg })
hi("DiffviewFilePanelPath",        { fg = p.fg_dim })
hi("DiffviewFilePanelInsertions",  { fg = p.git_add })
hi("DiffviewFilePanelDeletions",   { fg = p.git_del })
hi("DiffviewFolderSign",           { fg = p.blue })
