'use strict';
// Prints the CSP 'sha256-…' sources for the inline loader scripts that
// firebase_core_web injects to import the Firebase JS SDK from
// https://www.gstatic.com/firebasejs/<version>/. The script text is read from
// the locked firebase_core_web source in the pub cache, so it changes with
// the package. Re-run after `flutter pub upgrade` and update vercel.json.
//
//   node release_tools/csp_flutterfire_hashes.cjs            # print hashes
//   node release_tools/csp_flutterfire_hashes.cjs --check    # exit 1 if vercel.json differs
//
// Each service has two variants: browsers with Trusted Types (Chromium) and
// without (Firefox, Safari) build the same loader with different indentation.
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const crypto = require('node:crypto');

const root = path.join(__dirname, '..');
// Services registered by the web plugins this app uses (pubspec.yaml).
const SERVICES = [
  { file: 'firebase-app.js', windowVar: 'firebase_core' },
  { file: 'firebase-auth.js', windowVar: 'firebase_auth' },
  { file: 'firebase-firestore-pipelines.js', windowVar: 'firebase_firestore' },
  { file: 'firebase-messaging.js', windowVar: 'firebase_messaging' },
];

function lockedVersion(pkg) {
  const lock = fs.readFileSync(path.join(root, 'pubspec.lock'), 'utf8');
  const m = new RegExp(`\\n  ${pkg}:[\\s\\S]*?version: "([^"]+)"`).exec(lock);
  if (!m) throw Error(`${pkg} not in pubspec.lock`);
  return m[1];
}

function sourceDir() {
  const version = lockedVersion('firebase_core_web');
  const cache = process.env.PUB_CACHE || path.join(os.homedir(), '.pub-cache');
  const dir = path.join(cache, 'hosted', 'pub.dev', `firebase_core_web-${version}`, 'lib', 'src');
  if (!fs.existsSync(dir)) throw Error(`Run flutter pub get first (missing ${dir})`);
  return dir;
}

// Extracts the two loader templates exactly as written in the Dart source.
function templates(dir) {
  const src = fs.readFileSync(path.join(dir, 'firebase_core_web.dart'), 'utf8');
  const sdk = /supportedFirebaseJsSdkVersion = '([0-9.]+)'/.exec(fs.readFileSync(path.join(dir, 'firebase_sdk_version.dart'), 'utf8'))[1];
  const trusted = /policy\.createScript\(\s*'''([\s\S]*?)''',/.exec(src);
  const plain = /script\.text = '''([\s\S]*?)''';/.exec(src);
  if (!trusted || !plain) throw Error('firebase_core_web loader template changed; review the CSP by hand');
  // Dart drops the first line of a ''' string when it holds only whitespace.
  const dart = (t) => t.replace(/^[ \t]*\r?\n/, '');
  return { sdk, variants: [dart(trusted[1]), dart(plain[1])] };
}

function hashes() {
  const { sdk, variants } = templates(sourceDir());
  const out = [];
  for (const s of SERVICES) {
    const url = `https://www.gstatic.com/firebasejs/${sdk}/${s.file}`;
    for (const t of variants) {
      const text = t.replaceAll('$windowVar', s.windowVar).replaceAll('$stringUrl', url);
      out.push(`'sha256-${crypto.createHash('sha256').update(text, 'utf8').digest('base64')}'`);
    }
  }
  return { sdk, sources: out };
}

module.exports = { hashes, SERVICES };

if (require.main === module) {
  const { sdk, sources } = hashes();
  if (process.argv.includes('--check')) {
    const v = JSON.parse(fs.readFileSync(path.join(root, 'vercel.json'), 'utf8'));
    const csp = v.headers.flatMap((h) => h.headers).find((h) => /^Content-Security-Policy/.test(h.key)).value;
    const scriptSrc = csp.split(';').map((d) => d.trim()).find((d) => d.startsWith('script-src '));
    const missing = sources.filter((s) => !scriptSrc.includes(s));
    if (missing.length) { console.error(`vercel.json script-src lacks ${missing.length} FlutterFire loader hash(es) for SDK ${sdk}. Run this tool and update it.`); process.exit(1); }
    console.log(`CSP FlutterFire loader hashes match (Firebase JS SDK ${sdk}).`);
  } else {
    console.log(`Firebase JS SDK ${sdk}`);
    console.log(sources.join(' '));
  }
}
