-- Feed each command's keys to Neovim and look at what they did.
local function json(path) return vim.json.decode(table.concat(vim.fn.readfile(path), '\n')) end

-- Keep the system clipboard out of it.
local clip = { ['+'] = { {}, 'v' }, ['*'] = { {}, 'v' } }
local function copy(name) return function(lines, kind) clip[name] = { lines, kind } end end
local function paste(name) return function() return clip[name] end end
vim.g.clipboard = {
  name = 'test',
  copy = { ['+'] = copy('+'), ['*'] = copy('*') },
  paste = { ['+'] = paste('+'), ['*'] = paste('*') },
}

local keys = json(vim.fn.argv(0))
local items = {}
for _, item in ipairs(json(vim.fn.argv(1)).items) do items[item.uid] = item end

-- { command, lines before, cursor {line, column from 1}, keys that follow, lines after, options }
-- "|" in the option at gives the expected cursor; reg the expected register.
local B = { 'one two three', 'four five six', 'seven eight' }
local cases = {
  { 'editing.cDollar', { 'one two' }, { 1, 5 }, 'X', { 'one X' } },
  { 'editing.cc', B, { 2, 3 }, 'X', { B[1], 'X', B[3] } },
  { 'editing.ciw', { 'one two' }, { 1, 6 }, 'X', { 'one X' } },
  { 'editing.cw', { 'one two' }, { 1, 1 }, 'X', { 'X two' } },
  { 'editing.r', { 'abc' }, { 1, 2 }, 'X', { 'aXc' } },
  { 'editing.R', { 'abc' }, { 1, 1 }, 'XY', { 'XYc' } },
  { 'editing.J', { 'a', 'b' }, { 1, 1 }, '', { 'a b' } },
  { 'editing.gJ', { 'a', 'b' }, { 1, 1 }, '', { 'ab' } },
  { 'editing.toggleChar', { 'abc' }, { 1, 1 }, '', { 'Abc' } },
  { 'editing.gTilde', { 'abc De' }, { 1, 1 }, '$', { 'ABC dE' } },
  { 'editing.gu', { 'ABC' }, { 1, 1 }, '$', { 'abc' } },
  { 'editing.gU', { 'abc' }, { 1, 1 }, '$', { 'ABC' } },
  { 'editing.s', { 'abc' }, { 1, 1 }, 'X', { 'Xbc' } },
  { 'editing.S', { 'abc' }, { 1, 2 }, 'X', { 'X' } },
  { 'editing.xp', { 'abc' }, { 1, 1 }, '', { 'bac' } },
  { 'editing.Ctrla', { 'n 7' }, { 1, 1 }, '', { 'n 8' } },
  { 'editing.Ctrlx', { 'n 7' }, { 1, 1 }, '', { 'n 6' } },
  { 'editing.addBlankBelow', { 'a', 'b' }, { 1, 1 }, '', { 'a', '', 'b' } },
  { 'editing.duplicateLine', { 'a', 'b' }, { 1, 1 }, '', { 'a', 'a', 'b' } },
  { 'editing.moveLineDown', { 'a', 'b' }, { 1, 1 }, '', { 'b', 'a' } },
  { 'editing.moveLineUp', { 'a', 'b' }, { 2, 1 }, '', { 'b', 'a' } },
  { 'editing.sort', { 'b', 'a' }, { 1, 1 }, '', { 'a', 'b' } },
  { 'editing.sortUnique', { 'b', 'a', 'b' }, { 1, 1 }, '', { 'a', 'b' } },
  { 'editing.stripTrailing', { 'a  ', 'b\t', 'c' }, { 1, 1 }, '', { 'a', 'b', 'c' } },
  { 'editing.normal', { 'a', 'b' }, { 1, 1 }, 'A;<CR>', { 'a;', 'b;' } },
  { 'editing.changeMatch', { 'x foo foo' }, { 1, 1 }, 'X', { 'x X foo' }, { search = 'foo' } },
  { 'textObjects.changeQuotes', { 'a "b c" d' }, { 1, 5 }, 'X', { 'a "X" d' } },
  { 'textObjects.changeSingle', { "a 'b c' d" }, { 1, 5 }, 'X', { "a 'X' d" } },
  { 'textObjects.changeParens', { 'f(a, b)' }, { 1, 4 }, 'X', { 'f(X)' } },
  { 'textObjects.changeBraces', { 'f{a b}' }, { 1, 4 }, 'X', { 'f{X}' } },
  { 'textObjects.changeBrackets', { 'f[a b]' }, { 1, 4 }, 'X', { 'f[X]' } },
  { 'textObjects.changeTag', { '<b>hi</b>' }, { 1, 4 }, 'X', { '<b>X</b>' } },
  { 'textObjects.deleteQuotes', { 'a "b c" d' }, { 1, 5 }, '', { 'a "" d' } },
  { 'textObjects.deleteParens', { 'f(a, b)' }, { 1, 4 }, '', { 'f()' } },
  { 'textObjects.deleteAParens', { 'f(a, b)' }, { 1, 4 }, '', { 'f' } },
  { 'textObjects.deleteBraces', { 'f{a b}' }, { 1, 4 }, '', { 'f{}' } },
  { 'textObjects.deleteATag', { 'x<b>hi</b>' }, { 1, 5 }, '', { 'x' } },
  { 'textObjects.deletePara', { 'a', 'b', '', 'c' }, { 1, 1 }, '', { 'c' } },
  { 'textObjects.yankQuotes', { 'a "b c" d' }, { 1, 5 }, '', { 'a "b c" d' }, { reg = { '"', 'b c' } } },
  { 'textObjects.yankParens', { 'f(a, b)' }, { 1, 4 }, '', { 'f(a, b)' }, { reg = { '"', 'a, b' } } },
  { 'textObjects.selectWord', { 'one two' }, { 1, 6 }, 'd', { 'one ' } },
  { 'textObjects.selectPara', { 'a', 'b', '', 'c' }, { 1, 1 }, 'd', { '', 'c' } },
  { 'markingText.all', B, { 2, 1 }, 'd', { '' } },
  { 'markingText.aw', { 'one two three' }, { 1, 5 }, 'd', { 'one three' } },
  { 'markingText.ab', { 'f(a, b)' }, { 1, 4 }, 'd', { 'f' } },
  { 'markingText.aB', { 'f{a b}' }, { 1, 4 }, 'd', { 'f' } },
  { 'markingText.at', { 'x<b>hi</b>' }, { 1, 5 }, 'd', { 'x' } },
  { 'markingText.ib', { 'f(a, b)' }, { 1, 4 }, 'd', { 'f()' } },
  { 'markingText.iB', { 'f{a b}' }, { 1, 4 }, 'd', { 'f{}' } },
  { 'markingText.it', { '<b>hi</b>' }, { 1, 5 }, 'd', { '<b></b>' } },
  { 'markingText.iQuote', { 'a "b c" d' }, { 1, 5 }, 'd', { 'a "" d' } },
  { 'markingText.o', { 'abcdef' }, { 1, 3 }, 'hd', { 'aef' }, { select = 'l' } },
  { 'markingText.O', { 'abcd', 'abcd' }, { 1, 2 }, 'hd', { 'd', 'd' }, { visual = '<C-v>', select = 'jl' } },
  { 'visualCommands.greaterThan', { 'a' }, { 1, 1 }, '', { '\ta' } },
  { 'visualCommands.lessThan', { '\ta' }, { 1, 1 }, '', { 'a' } },
  { 'visualCommands.y', { 'abc' }, { 1, 1 }, '', { 'abc' }, { select = 'l', reg = { '"', 'ab' } } },
  { 'visualCommands.d', { 'abc' }, { 1, 1 }, '', { 'c' }, { select = 'l' } },
  { 'visualCommands.c', { 'abc' }, { 1, 1 }, 'X', { 'Xc' }, { select = 'l' } },
  { 'visualCommands.r', { 'abc' }, { 1, 1 }, 'X', { 'XXc' }, { select = 'l' } },
  { 'visualCommands.p', { 'abc' }, { 1, 1 }, '', { 'Zc' }, { select = 'l', set = { '"', 'Z' } } },
  { 'visualCommands.J', { 'a', 'b' }, { 1, 1 }, '', { 'a b' }, { select = 'j' } },
  { 'visualCommands.tilde', { 'aBc' }, { 1, 1 }, '', { 'Abc' }, { select = 'l' } },
  { 'visualCommands.u', { 'ABC' }, { 1, 1 }, '', { 'abC' }, { select = 'l' } },
  { 'visualCommands.U', { 'abc' }, { 1, 1 }, '', { 'ABc' }, { select = 'l' } },
  { 'visualCommands.blockInsert', { 'ab', 'ab' }, { 1, 2 }, 'X', { 'aXb', 'aXb' }, { visual = '<C-v>', select = 'j' } },
  { 'visualCommands.blockAppend', { 'ab', 'ab' }, { 1, 1 }, 'X', { 'aXb', 'aXb' }, { visual = '<C-v>', select = 'j' } },
  { 'visualCommands.blockAppendEnd', { 'a', 'abc' }, { 1, 1 }, 'X', { 'aX', 'abcX' }, { visual = '<C-v>', select = 'j' } },
  { 'visualCommands.sequence', { '0', '0', '0' }, { 1, 1 }, '', { '1', '2', '3' }, { select = 'jj' } },
  { 'visualCommands.commandLine', { 'a', 'b', 'c' }, { 1, 1 }, 'd<CR>', { 'c' }, { select = 'j' } },
  { 'visualCommands.substitute', { 'aa', 'aa', 'aa' }, { 1, 1 }, 'a/X/g<CR>', { 'XX', 'XX', 'aa' }, { select = 'j' } },
  { 'registers.pasteRegisterX', { 'a' }, { 1, 1 }, '', { 'aZ' }, { set = { 'x', 'Z' } } },
  { 'registers.yankIntoRegisterX', { 'abc' }, { 1, 1 }, '', { 'abc' }, { select = 'l', reg = { 'x', 'ab' } } },
  { 'registers.quotePlusy', { 'abc' }, { 1, 1 }, '', { 'abc' }, { select = 'l', reg = { '+', 'ab' } } },
  { 'registers.quotePlusp', { 'a' }, { 1, 1 }, '', { 'aZ' }, { set = { '+', 'Z' } } },
  { 'registers.yankLineClipboard', B, { 2, 1 }, '', B, { reg = { '+', B[2] .. '\n' } } },
  { 'registers.yankAllClipboard', { 'a', 'b' }, { 1, 1 }, '', { 'a', 'b' }, { reg = { '+', 'a\nb\n' } } },
  { 'registers.pasteYanked', { 'a' }, { 1, 1 }, '', { 'aZ' }, { set = { '0', 'Z' } } },
  { 'registers.blackHole', { 'abc' }, { 1, 1 }, '$', { '' }, { set = { '"', 'Z' }, reg = { '"', 'Z' } } },
  { 'marks.yankToMarkA', { 'abcd' }, { 1, 1 }, '', { 'abcd' }, { mark = { 'a', 1, 2 }, reg = { '"', 'ab' } } },
  { 'marks.jumpPositionA', B, { 1, 1 }, '', B, { mark = { 'a', 2, 5 }, at = { 2, 6 } } },
  { 'marks.jumpLineA', B, { 1, 1 }, '', B, { mark = { 'a', 2, 5 }, at = { 2, 1 } } },
  { 'macros.recordA', { 'abc' }, { 1, 1 }, 'xq', { 'bc' }, { reg = { 'a', 'x' } } },
  { 'macros.runA', { 'abc' }, { 1, 1 }, '', { 'bc' }, { set = { 'a', 'x' } } },
  { 'macros.runOnLines', { 'abc', 'abc' }, { 1, 1 }, '', { 'bc', 'bc' }, { set = { 'a', 'x' } } },
  { 'cutAndPaste.yy', B, { 2, 1 }, '', B, { reg = { '"', B[2] .. '\n' } } },
  { 'cutAndPaste.twoyy', B, { 1, 1 }, '', B, { reg = { '"', B[1] .. '\n' .. B[2] .. '\n' } } },
  { 'cutAndPaste.yw', B, { 1, 1 }, '', B, { reg = { '"', 'one ' } } },
  { 'cutAndPaste.yiw', B, { 1, 6 }, '', B, { reg = { '"', 'two' } } },
  { 'cutAndPaste.yaw', B, { 1, 6 }, '', B, { reg = { '"', 'two ' } } },
  { 'cutAndPaste.yDollar', B, { 1, 5 }, '', B, { reg = { '"', 'two three' } } },
  { 'cutAndPaste.p', { 'ab' }, { 1, 1 }, '', { 'aZb' }, { set = { '"', 'Z' } } },
  { 'cutAndPaste.P', { 'ab' }, { 1, 1 }, '', { 'Zab' }, { set = { '"', 'Z' } } },
  { 'cutAndPaste.dd', B, { 2, 1 }, '', { B[1], B[3] } },
  { 'cutAndPaste.twodd', B, { 1, 1 }, '', { B[3] } },
  { 'cutAndPaste.dw', { 'one two' }, { 1, 1 }, '', { 'two' } },
  { 'cutAndPaste.diw', { 'one two x' }, { 1, 6 }, '', { 'one  x' } },
  { 'cutAndPaste.daw', { 'one two x' }, { 1, 6 }, '', { 'one x' } },
  { 'cutAndPaste.dDollar', { 'one two' }, { 1, 4 }, '', { 'one' } },
  { 'cutAndPaste.dZero', { 'one two' }, { 1, 5 }, '', { 'two' } },
  { 'cutAndPaste.x', { 'abc' }, { 1, 2 }, '', { 'ac' } },
  { 'cutAndPaste.X', { 'abc' }, { 1, 2 }, '', { 'bc' } },
  { 'cutAndPaste.threeToFiveD', { '1', '2', '3', '4', '5', '6' }, { 1, 1 }, '', { '1', '2', '6' } },
  { 'cutAndPaste.toEndD', B, { 2, 1 }, '', { B[1] } },
  { 'cutAndPaste.toStartD', B, { 2, 1 }, '', { B[3] } },
  { 'cutAndPaste.deleteAll', B, { 2, 1 }, '', { '' } },
  { 'cutAndPaste.gPatternD', B, { 1, 1 }, 'five/d<CR>', { B[1], B[3] } },
  { 'cutAndPaste.gNotPatternD', B, { 1, 1 }, 'five/d<CR>', { B[2] } },
  { 'cutAndPaste.blankLinesD', { 'a', '', '  ', 'b' }, { 1, 1 }, '', { 'a', 'b' } },
  { 'indentText.greaterThanGreaterThan', { 'a' }, { 1, 1 }, '', { '\ta' } },
  { 'indentText.lessThanLessThan', { '\ta' }, { 1, 1 }, '', { 'a' } },
  { 'indentText.greaterThanPercent', { '{', 'a', '}' }, { 1, 1 }, '', { '\t{', '\ta', '\t}' } },
  { 'indentText.lessThanPercent', { '\t{', '\ta', '\t}' }, { 1, 2 }, '', { '{', 'a', '}' } },
  { 'indentText.greaterThanib', { '(', 'a', ')' }, { 2, 1 }, '', { '(', '\ta', ')' } },
  { 'indentText.greaterThanat', { '<b>', 'a', '</b>' }, { 2, 1 }, '', { '\t<b>', '\ta', '\t</b>' } },
  { 'indentText.=iB', { '{', 'a', '}' }, { 2, 1 }, '', { '{', '\ta', '}' }, { cindent = true } },
  { 'indentText.=Percent', { '{', 'a', '}' }, { 1, 1 }, '', { '{', '\ta', '}' }, { cindent = true } },
  { 'indentText.gg=G', { '{', 'a', '}' }, { 3, 1 }, '', { '{', '\ta', '}' }, { cindent = true } },
  { 'indentText.lineIndent', { '{', 'a', '}' }, { 2, 1 }, '', { '{', '\ta', '}' }, { cindent = true } },
  { 'insertMode.i', { 'ab' }, { 1, 2 }, 'X', { 'aXb' } },
  { 'insertMode.I', { ' ab' }, { 1, 3 }, 'X', { ' Xab' } },
  { 'insertMode.gI', { ' ab' }, { 1, 3 }, 'X', { 'X ab' } },
  { 'insertMode.a', { 'ab' }, { 1, 1 }, 'X', { 'aXb' } },
  { 'insertMode.A', { 'ab' }, { 1, 1 }, 'X', { 'abX' } },
  { 'insertMode.o', { 'a', 'b' }, { 1, 1 }, 'X', { 'a', 'X', 'b' } },
  { 'insertMode.O', { 'a', 'b' }, { 2, 1 }, 'X', { 'a', 'X', 'b' } },
  { 'insertMode.ea', { 'one two' }, { 1, 1 }, 'X', { 'oneX two' } },
  { 'insertMode.ctrlPlush', { '' }, { 1, 1 }, '', { 'a' }, { typed = 'ab' } },
  { 'insertMode.ctrlPlusw', { '' }, { 1, 1 }, '', { 'one ' }, { typed = 'one two' } },
  { 'insertMode.ctrlPlusu', { '' }, { 1, 1 }, 'X', { 'X' }, { typed = 'one two' } },
  { 'insertMode.ctrlPlusj', { '' }, { 1, 1 }, 'X', { 'a', 'X' }, { typed = 'a' } },
  { 'insertMode.ctrlPlust', { '' }, { 1, 1 }, '', { '\ta' }, { typed = 'a' } },
  { 'insertMode.ctrlPlusd', { '\t' }, { 1, 1 }, '', { 'a' }, { typed = 'a' } },
  { 'insertMode.ctrlPlusn', { 'zebra', '' }, { 2, 1 }, '', { 'zebra', 'zebra' }, { typed = 'ze' } },
  { 'insertMode.ctrlPlusp', { 'zebra', '' }, { 2, 1 }, '', { 'zebra', 'zebra' }, { typed = 'ze' } },
  { 'insertMode.completeLine', { 'zebra crossing', '' }, { 2, 1 }, '', { 'zebra crossing', 'zebra crossing' }, { typed = 'ze' } },
  { 'insertMode.ctrlPlusrx', { '' }, { 1, 1 }, 'x', { 'Z' }, { typed = '', set = { 'x', 'Z' } } },
  { 'insertMode.insertYank', { '' }, { 1, 1 }, '', { 'Z' }, { typed = '', set = { '0', 'Z' } } },
  { 'insertMode.CtrlrEqual', { '' }, { 1, 1 }, '1+2<CR>', { '3' }, { typed = '' } },
  { 'insertMode.ctrlPlusox', { 'abc' }, { 1, 2 }, 'x', { 'ac' }, { typed = '' } },
  { 'insertMode.ctrlPlusy', { 'up', '' }, { 2, 1 }, '', { 'up', 'u' }, { typed = '' } },
  { 'insertMode.ctrlPluse', { '', 'dn' }, { 1, 1 }, '', { 'd', 'dn' }, { typed = '' } },
  { 'insertMode.digraph', { '' }, { 1, 1 }, 'e:', { 'ë' }, { typed = '' } },
  { 'insertMode.literal', { '' }, { 1, 1 }, 'u3042', { 'あ' }, { typed = '' } },
  { 'cursorMovement.zero', B, { 1, 5 }, '', B, { at = { 1, 1 } } },
  { 'cursorMovement.dollar', B, { 1, 1 }, '', B, { at = { 1, 13 } } },
  { 'cursorMovement.G', B, { 1, 1 }, '', B, { at = { 3, 1 } } },
  { 'cursorMovement.gg', B, { 3, 1 }, '', B, { at = { 1, 1 } } },
  { 'cursorMovement.w', B, { 1, 1 }, '', B, { at = { 1, 5 } } },
  { 'cursorMovement.e', B, { 1, 1 }, '', B, { at = { 1, 3 } } },
  { 'cursorMovement.b', B, { 1, 5 }, '', B, { at = { 1, 1 } } },
  { 'cursorMovement.ge', B, { 1, 5 }, '', B, { at = { 1, 3 } } },
  { 'cursorMovement.fx', B, { 1, 1 }, 't', B, { at = { 1, 5 } } },
  { 'cursorMovement.tx', B, { 1, 1 }, 't', B, { at = { 1, 4 } } },
  { 'cursorMovement.Fx', B, { 1, 13 }, 't', B, { at = { 1, 9 } } },
  { 'cursorMovement.Tx', B, { 1, 13 }, 't', B, { at = { 1, 10 } } },
  { 'cursorMovement.percent', { 'f(a)' }, { 1, 2 }, '', { 'f(a)' }, { at = { 1, 4 } } },
  { 'cursorMovement.unmatchedOpen', { 'f{ab}' }, { 1, 4 }, '', { 'f{ab}' }, { at = { 1, 2 } } },
  { 'cursorMovement.unmatchedClose', { 'f{ab}' }, { 1, 3 }, '', { 'f{ab}' }, { at = { 1, 5 } } },
  { 'cursorMovement.plus', B, { 1, 5 }, '', B, { at = { 2, 1 } } },
  { 'cursorMovement.minus', B, { 2, 5 }, '', B, { at = { 1, 1 } } },
  { 'searchAndReplace.forwardSlashPattern', B, { 1, 1 }, 'five<CR>', B, { at = { 2, 6 } } },
  { 'searchAndReplace.questionMarkPattern', B, { 3, 1 }, 'five<CR>', B, { at = { 2, 6 } } },
  { 'searchAndReplace.backslashVpattern', B, { 1, 1 }, '(five|six)<CR>', B, { at = { 2, 6 } } },
  { 'searchAndReplace.ignoreCase', B, { 1, 1 }, 'FIVE<CR>', B, { at = { 2, 6 } } },
  { 'searchAndReplace.asterisk', { 'ab', 'ab' }, { 1, 1 }, '', { 'ab', 'ab' }, { at = { 2, 1 } } },
  { 'searchAndReplace.hash', { 'ab', 'ab' }, { 2, 1 }, '', { 'ab', 'ab' }, { at = { 1, 1 } } },
  { 'searchAndReplace.gn', { 'x foo' }, { 1, 1 }, 'd', { 'x ' }, { search = 'foo' } },
  { 'searchAndReplace.substituteLine', { 'aa', 'aa' }, { 1, 1 }, 'a/X/g<CR>', { 'XX', 'aa' } },
  { 'searchAndReplace.colonPercentForwardSlashOldForwardSlashNewForwardSlashg', { 'aa', 'aa' }, { 1, 1 }, 'a/X/g<CR>', { 'XX', 'XX' } },
  { 'searchAndReplace.global', { 'ab', 'cd' }, { 1, 1 }, 'a/s/b/X/<CR>', { 'aX', 'cd' } },
  { 'regex.replacePattern', { 'ab' }, { 1, 1 }, 'b/new &/<CR>', { 'anew b' } },
  { 'workingWithMultipleFiles.readCommand', { 'a' }, { 1, 1 }, 'echo hi<CR>', { 'a', 'hi' } },
  { 'editing.filter', { 'b', 'a' }, { 1, 1 }, 'sort<CR>', { 'a', 'b' } },
  { 'neovim.comment', { 'a' }, { 1, 1 }, '', { '# a' }, { comment = '# %s' } },
  { 'neovim.commentVisual', { 'a', 'b', 'c' }, { 1, 1 }, '', { '# a', '# b', 'c' }, { comment = '# %s', select = 'j' } },
}

-- Options: what each toggle or setting has to change.
local options = {
  ['settings.number'] = 'number', ['settings.relativenumber'] = 'relativenumber', ['settings.wrap'] = 'wrap',
  ['settings.list'] = 'list', ['settings.hlsearch'] = 'hlsearch', ['settings.ignorecase'] = 'ignorecase',
  ['settings.cursorline'] = 'cursorline', ['settings.expandtab'] = 'expandtab',
  ['spell.setSpellEnUs'] = 'spell',
}

-- Commands that leave Neovim, start a program or wait for a reply: only looked up.
local lookup = {
  ['exiting.colonw'] = 'write', ['exiting.colonwq'] = 'wq', ['exiting.colonq'] = 'quit', ['exiting.colonqbang'] = 'quit',
  ['exiting.colonwqa'] = 'wqall', ['exiting.quitAll'] = 'qall', ['exiting.quitAllBang'] = 'qall',
  ['exiting.colonwsudo'] = 'write', ['exiting.update'] = 'update', ['global.colonTerminal'] = 'terminal',
  ['misc.make'] = 'make', ['neovim.checkhealth'] = 'checkhealth', ['global.K'] = 'Man', ['marks.gx'] = 'Man',
}

local failures = {}
local function fail(id, message) table.insert(failures, id .. ': ' .. message) end
local function feed(text) vim.api.nvim_feedkeys(vim.keycode(text), 'tx', false) end

local function prepare(lines, cursor, o)
  vim.cmd('silent! only | silent! tabonly | silent! %bwipeout!')
  vim.cmd('enew!')
  vim.o.shiftwidth, vim.o.tabstop, vim.o.expandtab = 8, 8, false
  vim.o.autoindent, vim.o.showmatch = false, false
  vim.bo.cindent = o.cindent or false
  if o.comment then vim.bo.commentstring = o.comment end
  vim.api.nvim_buf_set_lines(0, 0, -1, true, lines)
  vim.fn.setreg('"', '')
  if o.set then vim.fn.setreg(o.set[1], o.set[2]) end
  if o.search then vim.fn.setreg('/', o.search) end
  if o.mark then vim.api.nvim_buf_set_mark(0, o.mark[1], o.mark[2], o.mark[3], {}) end
  vim.api.nvim_win_set_cursor(0, { cursor[1], cursor[2] - 1 })
  vim.v.errmsg = ''
end

local function before(item, o)
  local mode = item.variables.mode
  if mode == 'x' then return (o.visual or 'v') .. (o.select or '') end
  if mode == 'i' then return 'a' .. (o.typed or '') end
  return ''
end

local tested = {}
for _, case in ipairs(cases) do
  local id, lines, cursor, follow, expected, o = unpack(case)
  o = o or {}
  tested[id] = true
  if not items[id] then fail(id, 'no such command') else
    prepare(lines, cursor, o)
    local start = before(items[id], o)
    if items[id].variables.mode == 'i' and o.typed == '' then start = 'i' end
    local ok, err = pcall(feed, start .. keys[id] .. follow)
    local got = vim.api.nvim_buf_get_lines(0, 0, -1, true)
    if not ok then fail(id, err) end
    if not vim.deep_equal(got, expected) then fail(id, vim.inspect(got) .. ' instead of ' .. vim.inspect(expected)) end
    if o.reg and vim.fn.getreg(o.reg[1]) ~= o.reg[2] then fail(id, 'register holds ' .. vim.inspect(vim.fn.getreg(o.reg[1]))) end
    if o.at then
      local at = vim.api.nvim_win_get_cursor(0)
      if at[1] ~= o.at[1] or at[2] + 1 ~= o.at[2] then fail(id, 'cursor at ' .. at[1] .. ',' .. at[2] + 1) end
    end
  end
end

for id, option in pairs(options) do
  tested[id] = true
  prepare(B, { 1, 1 }, {})
  local old = vim.o[option]
  feed(keys[id])
  if vim.o[option] == old then fail(id, option .. ' did not change') end
  vim.o[option] = old
end

tested['settings.setFencUtf'] = true
prepare(B, { 1, 1 }, {})
vim.bo.fileencoding = 'latin1'
feed(keys['settings.setFencUtf'])
if vim.bo.fileencoding ~= 'utf-8' then fail('settings.setFencUtf', 'encoding is ' .. vim.bo.fileencoding) end

for id, command in pairs(lookup) do
  tested[id] = true
  if not items[id] then fail(id, 'no such command')
  elseif vim.fn.exists(':' .. command) ~= 2 then fail(id, 'no command ' .. command) end
end

-- Every other command has to be one Neovim knows.
local unknown = { E492 = true, E488 = true, E518 = true, E474 = true, E475 = true, E471 = true, E10 = true, E464 = true }
local smoke = 0
for id, item in pairs(items) do
  local typed, mode = keys[id], item.variables.mode
  if not tested[id] and typed ~= '' and mode ~= 't' then
    smoke = smoke + 1
    prepare(B, { 1, 1 }, {})
    local _, err = pcall(feed, before(item, {}) .. typed .. '<Esc>')
    local message = vim.v.errmsg .. ' ' .. tostring(err or '')
    local code = message:match('E%d+')
    if code and unknown[code] then fail(id, message) end
    if vim.fn.reg_recording() ~= '' then feed('q') end
    if vim.fn.getcmdwintype() ~= '' then vim.cmd('quit') end
    local name = typed:match('^<Esc>:([%a]+)')
    if name and vim.fn.exists(':' .. name) ~= 2 and vim.fn.exists(':' .. name) ~= 1 then fail(id, 'no command ' .. name) end
  end
end

local out = string.format('%d checked by result, %d by name, %d run without an unknown command, %d failed\n',
  #cases + vim.tbl_count(options), vim.tbl_count(lookup), smoke, #failures)
io.stdout:write(table.concat(failures, '\n') .. '\n' .. out)
vim.cmd(#failures == 0 and 'qall!' or 'cquit')
