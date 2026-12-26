// Print, for every command, the keys send_keys.js would type, as Neovim input.
ObjC.import('Foundation');
function read(path) { return ObjC.unwrap($.NSString.stringWithContentsOfFileEncodingError(path, 4, null)); }
function run(argv) {
  const source = read(argv[0] + '/workflow/send_keys.js').split('\nfunction selectAsciiInput')[0];
  const tokens = new Function(source + '\nreturn tokens;')();
  const result = {};
  for (const item of JSON.parse(read(argv[0] + '/workflow/compiled/en_us.json')).items) {
    const v = item.variables;
    result[item.uid] = v.send === '' ? '' : tokens(v.send, v.mode).map(t =>
      t.key ? `<${t.key}>` : t.control ? `<C-${t.control}>` : t.text.replace(/</g, '<lt>')).join('');
  }
  return JSON.stringify(result);
}
