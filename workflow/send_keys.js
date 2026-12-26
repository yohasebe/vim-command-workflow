// Type a Vim command into the frontmost application.
// The command arrives in the environment: "send" in Vim's key notation, "mode"
// as in data/commands.txt, and "ascii_input" ("1" to leave a non-Latin input
// source first, so that the keys are not taken as text to convert).

// Split Vim's key notation into text, special keys and control keys.
function tokens(send, mode) {
  if (mode === 't') return [{ text: send }];
  const list = mode === 'n' ? [{ key: 'Esc' }] : [];
  for (const m of send.matchAll(/<(Esc|CR|Tab)>|<C-(.)>|([^<]+|<)/g)) {
    if (m[1]) list.push({ key: m[1] });
    else if (m[2]) list.push({ control: m[2] });
    else list.push({ text: m[3] });
  }
  return list;
}

// Leaves the input source it selects in place.
function selectAsciiInput() {
  ObjC.import('Carbon');
  ObjC.bindFunction('TISCopyCurrentASCIICapableKeyboardInputSource', ['id', []]);
  ObjC.bindFunction('TISSelectInputSource', ['int', ['id']]);
  if ($.TISSelectInputSource($.TISCopyCurrentASCIICapableKeyboardInputSource()) !== 0) {
    throw new Error('cannot switch to a Latin input source');
  }
  delay(0.05);
}

function run() {
  const get = name => ObjC.unwrap($.NSProcessInfo.processInfo.environment.objectForKey(name)) || '';
  const send = get('send');
  const mode = get('mode');
  if (send === '' || !['n', 'x', 'i', 'r', 't'].includes(mode)) return;

  if (get('ascii_input') === '1') selectAsciiInput();
  const codes = { Esc: 53, CR: 36, Tab: 48 };
  const events = Application('System Events');
  for (const token of tokens(send, mode)) {
    if (token.key) {
      events.keyCode(codes[token.key]);
      // A terminal reads Esc and a key that follows at once as Alt and the key.
      if (token.key === 'Esc') delay(0.1);
    } else if (token.control) {
      events.keystroke(token.control, { using: 'control down' });
    } else {
      events.keystroke(token.text);
    }
  }
}
