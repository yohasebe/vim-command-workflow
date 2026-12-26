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
  { 'editing.dot', { 'abc' }, { 1, 1 }, '', { 'c' }, { first = 'x' } },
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
  { 'macros.stopRecording', { 'abc' }, { 1, 1 }, '', { 'abc' }, { reg = { 'a', 'l' } } },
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
  { 'searchAndReplace.repeatSubstitute', { 'foo bar', 'foo bar' }, { 1, 1 }, '', { 'foo X', 'foo X' }, { substitute = 's/foo/X/', search = 'bar' } },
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

-- Commands that leave Neovim, start a program or open something: not run.
local not_run = {
  'exiting.colonw', 'exiting.colonwq', 'exiting.colonq', 'exiting.colonqbang', 'exiting.colonwqa', 'exiting.quitAll',
  'exiting.quitAllBang', 'exiting.colonwsudo', 'exiting.update', 'global.colonTerminal', 'global.K', 'misc.make',
  'marks.gx', 'neovim.checkhealth',
}

-- What is typed when it is not simply what is shown: "Esc and the keys", with
-- Enter for a ":" command that has nothing optional and nothing to fill in.
local typed = {
  ['exiting.colonw'] = '<Esc>:w<CR>', ['exiting.colonwq'] = '<Esc>:wq<CR>', ['exiting.colonq'] = '<Esc>:q<CR>',
  ['exiting.colonqbang'] = '<Esc>:q!<CR>', ['exiting.quitAll'] = '<Esc>:qa<CR>',
  ['exiting.colonwsudo'] = '<Esc>:w !sudo tee %:S', ['exiting.update'] = '<Esc>:up<CR>',
  ['exiting.writeFile'] = '<Esc>:w ', ['global.colonTerminal'] = '<Esc>:ter<CR>', ['misc.make'] = '<Esc>:mak<CR>',
  ['neovim.checkhealth'] = '<Esc>:checkh<CR>', ['tabs.colonTabNew'] = '<Esc>:tabnew ',
  ['tabs.gt'] = '<Esc>gt', ['tabs.gT'] = '<Esc>gT', ['tabs.hashgt'] = '', ['cursorMovement.column'] = '',
  ['diff.do'] = '<Esc>do', ['diff.dp'] = '<Esc>dp', ['workingWithMultipleFiles.colonls'] = '<Esc>:ls<CR>',
  ['workingWithMultipleFiles.windowOnly'] = '<Esc><C-w>o', ['cursorMovement.fiveG'] = '<Esc>5gg',
  ['regex.backSlashEqual'] = '\\=',
}

-- Commands that rightly complain about having nothing to work on here.
local complaints = {
  ['diff.do'] = 'E99',
  ['diff.dp'] = 'E99',
  ['folds.za'] = 'E490',
  ['folds.zc'] = 'E490',
  ['folds.zd'] = 'E490',
  ['folds.zo'] = 'E490',
  ['global.closePane'] = 'E444',
  ['insertMode.completeOmni'] = 'E764',
  ['marks.backtick0'] = 'E20',
  ['marks.backtickBacktick'] = 'E20',
  ['marks.ctrlPlusCloseSquare'] = 'E426',
  ['marks.gf'] = 'E447',
  ['marks.lastInsert'] = 'E20',
  ['marks.tagBack'] = 'E73',
  ['misc.cdFile'] = 'E499',
  ['searchMultipleFiles.coloncn'] = 'E42',
  ['searchMultipleFiles.coloncp'] = 'E42',
  ['searchMultipleFiles.lopen'] = 'E776',
  ['spell.closeBrackets'] = 'E756',
  ['spell.openBrackets'] = 'E756',
  ['spell.zg'] = 'E764',
  ['spell.zug'] = 'E764',
  ['spell.zw'] = 'E764',
  ['tabs.colontabc'] = 'E784',
  ['workingWithMultipleFiles.alternate'] = 'E23',
  ['workingWithMultipleFiles.colonWa'] = 'E141',
  ['workingWithMultipleFiles.colonbd'] = 'E89',
  ['workingWithMultipleFiles.ctrlPluswq'] = 'E173',
  ['workingWithMultipleFiles.explore'] = 'E499',
  ['workingWithMultipleFiles.reload'] = 'E32',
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
  if o.substitute then
    vim.cmd(o.substitute)
    vim.api.nvim_buf_set_lines(0, 0, -1, true, lines)
  end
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
  if o.first then return o.first end
  if mode == 'r' then return 'qal' end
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

-- What is typed has to agree with what is shown.
local function shown(item)
  local v, keys_shown = item.variables, item.variables.keys
  if v.mode == 't' then return keys_shown end
  local text = keys_shown:gsub('Ctrl%+(.) ?', '<C-%1>'):gsub('<C%-(.)> ?', '<C-%1>'):gsub('g <C', 'g<C')
    :gsub('g Tab', 'g<Tab>'):gsub('^Esc$', '<Esc>'):gsub('^%+ or Enter$', '+')
    :gsub(' or .*$', '')
  local command = text:match('^:')
  if command then text = text:gsub('%[%a+%]', '') end
  local open = text:find('{%w+}')
  if open then text = text:sub(1, open - 1) end
  if command and not open then text = text .. '<CR>' end
  return (v.mode == 'n' and '<Esc>' or '') .. text
end
for id, item in pairs(items) do
  local want = typed[id] or shown(item)
  local got = keys[id]:gsub('<lt>', '<')
  if got ~= want then fail(id, 'types ' .. got .. ' instead of ' .. want) end
end

local excluded = 0
for _, id in ipairs(not_run) do
  tested[id] = true
  excluded = excluded + 1
  if not items[id] then fail(id, 'no such command') end
end
for _, id in ipairs({ 'neovim.rename', 'neovim.codeAction', 'neovim.references', 'neovim.implementation', 'neovim.symbols',
  'neovim.nextDiagnostic', 'neovim.previousDiagnostic', 'neovim.showDiagnostic', 'neovim.comment', 'marks.gx' }) do
  if vim.fn.maparg(items[id].variables.send, 'n') == '' then fail(id, 'no mapping in Neovim') end
end

-- Every other command has to run without an error but those listed above.
local smoke, literal = 0, 0
local ids = vim.tbl_keys(items)
table.sort(ids)
for _, id in ipairs(ids) do
  local item = items[id]
  local mode = item.variables.mode
  if mode == 't' or keys[id] == '' then
    literal = literal + 1
  elseif not tested[id] then
    smoke = smoke + 1
    prepare(B, { 1, 1 }, { search = 'one', set = { 'a', 'l' } })
    local _, err = pcall(feed, before(item, {}) .. keys[id] .. '<Esc>')
    local message = vim.v.errmsg .. ' ' .. tostring(err or '')
    local code = message:match('E%d+')
    if code and complaints[id] ~= code then fail(id, message) end
    if complaints[id] and not code then fail(id, 'expected ' .. complaints[id]) end
    if vim.fn.reg_recording() ~= '' then feed('q') end
    if vim.fn.getcmdwintype() ~= '' then vim.cmd('quit') end
  end
end

-- Tabs, windows, buffers, folds, the quickfix list and diffs.
local function check(id, got, want)
  if not vim.deep_equal(got, want) then fail(id, vim.inspect(got) .. ' instead of ' .. vim.inspect(want)) end
end
local function count(what) return vim.fn[what]('$') end
prepare(B, { 1, 1 }, {})
feed(keys['tabs.emptyTab']) check('tabs.emptyTab', count('tabpagenr'), 2)
feed(keys['tabs.gt']) check('tabs.gt', vim.fn.tabpagenr(), 1)
feed(keys['tabs.gT']) check('tabs.gT', vim.fn.tabpagenr(), 2)
feed(keys['tabs.lastTab']) check('tabs.lastTab', vim.fn.tabpagenr(), 1)
feed(keys['tabs.colontabmove'] .. '2<CR>') check('tabs.colontabmove', vim.fn.tabpagenr(), 2)
feed(keys['tabs.colontabc']) check('tabs.colontabc', count('tabpagenr'), 1)
feed(keys['tabs.colonTabNew'] .. 'other<CR>') check('tabs.colonTabNew', vim.fn.bufname(), 'other')
feed(keys['tabs.colontabo']) check('tabs.colontabo', count('tabpagenr'), 1)
prepare(B, { 1, 1 }, {})
local W = 'workingWithMultipleFiles.'
feed(keys[W .. 'ctrlPlusws']) check(W .. 'ctrlPlusws', vim.fn.winlayout()[1], 'col')
feed(keys[W .. 'ctrlPluswj']) check(W .. 'ctrlPluswj', vim.fn.winnr(), 2)
feed(keys[W .. 'ctrlPluswk']) check(W .. 'ctrlPluswk', vim.fn.winnr(), 1)
feed(keys[W .. 'ctrlPlusww']) check(W .. 'ctrlPlusww', vim.fn.winnr(), 2)
feed(keys['tabs.ctrlPluswT']) check('tabs.ctrlPluswT', count('tabpagenr'), 2)
feed(keys[W .. 'ctrlPluswv']) check(W .. 'ctrlPluswv', vim.fn.winlayout()[1], 'row')
feed(keys[W .. 'ctrlPluswl']) check(W .. 'ctrlPluswl', vim.fn.winnr(), 2)
feed(keys[W .. 'ctrlPluswh']) check(W .. 'ctrlPluswh', vim.fn.winnr(), 1)
feed(keys[W .. 'windowOnly']) check(W .. 'windowOnly', count('winnr'), 1)
prepare(B, { 1, 1 }, {})
feed(keys[W .. 'colonsp'] .. 'other<CR>') check(W .. 'colonsp', vim.fn.bufname(), 'other')
feed(keys[W .. 'ctrlPluswq']) check(W .. 'ctrlPluswq', count('winnr'), 1)

prepare({ 'a', 'b', 'c', 'd' }, { 1, 1 }, {})
vim.wo.foldmethod = 'manual'
feed(keys['folds.zf'] .. 'j') check('folds.zf', vim.fn.foldclosed(1), 1)
feed(keys['folds.zo']) check('folds.zo', vim.fn.foldclosed(1), -1)
feed(keys['folds.zc']) check('folds.zc', vim.fn.foldclosed(1), 1)
feed(keys['folds.za']) check('folds.za', vim.fn.foldclosed(1), -1)
feed(keys['folds.closeAll']) check('folds.closeAll', vim.fn.foldclosed(1), 1)
feed(keys['folds.openAll']) check('folds.openAll', vim.fn.foldclosed(1), -1)
feed(keys['folds.zm']) check('folds.zm', vim.fn.foldclosed(1), 1)
feed(keys['folds.zr']) check('folds.zr', vim.fn.foldclosed(1), -1)
feed(keys['folds.zd']) check('folds.zd', vim.fn.foldlevel(1), 0)

prepare(B, { 1, 1 }, {})
local here = vim.api.nvim_get_current_buf()
vim.fn.setqflist({ { bufnr = here, lnum = 1, col = 1 }, { bufnr = here, lnum = 3, col = 1 } })
feed(keys['searchMultipleFiles.coloncn']) check('searchMultipleFiles.coloncn', vim.fn.line('.'), 3)
feed(keys['searchMultipleFiles.coloncp']) check('searchMultipleFiles.coloncp', vim.fn.line('.'), 1)
feed(keys['searchMultipleFiles.coloncopen']) check('searchMultipleFiles.coloncopen', vim.bo.buftype, 'quickfix')
feed(keys['searchMultipleFiles.coloncclose']) check('searchMultipleFiles.coloncclose', count('winnr'), 1)

for _, id in ipairs({ 'diff.do', 'diff.dp' }) do
  prepare({ 'a', 'b' }, { 1, 1 }, {})
  local left = vim.api.nvim_get_current_buf()
  feed(keys['diff.colonDiffthis'])
  vim.cmd('new')
  vim.api.nvim_buf_set_lines(0, 0, -1, true, { 'a', 'X' })
  feed(keys['diff.colonDiffthis'])
  feed('gg' .. keys['diff.closeSquarec']) check('diff.closeSquarec', vim.fn.line('.'), 2)
  feed(keys[id])
  local want = id == 'diff.do' and { 'a', 'b' } or { 'a', 'X' }
  check(id, vim.api.nvim_buf_get_lines(left, 0, -1, true), want)
  check(id, vim.api.nvim_buf_get_lines(0, 0, -1, true), want)
  feed(keys['diff.colonDiffoff']) check('diff.colonDiffoff', vim.wo.diff, false)
end

local results = #cases + vim.tbl_count(options) + 1
local out = string.format('%d commands: %d checked by result, %d run, %d not run, %d literal or copied; %d failures\n',
  vim.tbl_count(items), results, smoke, excluded, literal, #failures)
io.stdout:write(table.concat(failures, '\n') .. '\n' .. out)
vim.cmd(#failures == 0 and 'qall!' or 'cquit')
