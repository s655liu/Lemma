#!/usr/bin/env node
/**
 * Updates Lemma's iOS Bundle IDs, App Group ID, URL identifier, and Apple Team ID
 * atomically across all XcodeGen, Swift, Entitlements, and Plist files.
 *
 * Usage:
 *   npm run ios:configure -- --bundle-id com.yourdomain.lemma --team-id ABCDE12345
 *   npm run ios:configure -- --bundle-id com.yourdomain.lemma --app-group group.com.yourdomain.lemma --dry-run
 */

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const ROOT = path.resolve(__dirname, '..');
const IOS_DIR = path.join(ROOT, 'ios');

function printHelp() {
  console.log(`
Lemma iOS Identifier & Signing Configurator

Usage:
  node scripts/configure-ios-identifiers.mjs --bundle-id <reverse-dns> [--team-id <10-char-id>] [--app-group <group-id>] [--dry-run]
  npm run ios:configure <bundle-id> [team-id] [app-group]

Options:
  --bundle-id   Required. Main app Bundle ID (e.g. com.yourdomain.lemma).
                Widget Extension automatically becomes <bundle-id>.LemmaWidget.
  --team-id     Optional. 10-character Apple Developer Team ID (e.g. A1B2C3D4E5).
  --app-group   Optional. Shared App Group ID (defaults to group.<bundle-id>).
  --dry-run     Validate and preview updates without writing files.
  --help, -h    Show this help message.
`);
}

function parseArgs(argv) {
  const opts = { bundleId: null, teamId: null, appGroup: null, dryRun: false, help: false };
  const positional = [];
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === '--help' || arg === '-h') opts.help = true;
    else if (arg === '--dry-run') opts.dryRun = true;
    else if (arg === '--bundle-id') opts.bundleId = argv[++i] ?? null;
    else if (arg.startsWith('--bundle-id=')) opts.bundleId = arg.slice('--bundle-id='.length);
    else if (arg === '--team-id') opts.teamId = argv[++i] ?? null;
    else if (arg.startsWith('--team-id=')) opts.teamId = arg.slice('--team-id='.length);
    else if (arg === '--app-group') opts.appGroup = argv[++i] ?? null;
    else if (arg.startsWith('--app-group=')) opts.appGroup = arg.slice('--app-group='.length);
    else if (arg.startsWith('-')) {
      console.error(`Unknown flag: ${arg}`);
      process.exit(1);
    } else {
      positional.push(arg);
    }
  }
  if (!opts.bundleId && positional[0]) opts.bundleId = positional[0];
  if (!opts.teamId && positional[1]) opts.teamId = positional[1];
  if (!opts.appGroup && positional[2]) opts.appGroup = positional[2];
  return opts;
}

const opts = parseArgs(process.argv.slice(2));
if (opts.help) {
  printHelp();
  process.exit(0);
}

if (!opts.bundleId) {
  console.error('Error: --bundle-id is required (e.g. --bundle-id com.yourdomain.lemma)');
  printHelp();
  process.exit(1);
}

const BUNDLE_RE = /^[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+){2,}$/;
if (!BUNDLE_RE.test(opts.bundleId)) {
  console.error(`Error: Invalid --bundle-id "${opts.bundleId}". Expected reverse-DNS with at least 3 segments (e.g. com.yourdomain.lemma).`);
  process.exit(1);
}

if (opts.teamId !== null && !/^[A-Z0-9]{10}$/.test(opts.teamId)) {
  console.error(`Error: Invalid --team-id "${opts.teamId}". Apple Team IDs are exactly 10 uppercase alphanumeric characters.`);
  process.exit(1);
}

const bundleId = opts.bundleId;
const widgetBundleId = `${bundleId}.LemmaWidget`;
const bundlePrefix = bundleId.split('.').slice(0, -1).join('.');
const appGroup = opts.appGroup ?? `group.${bundleId}`;
const deeplinkName = `${bundleId}.deeplink`;

if (!appGroup.startsWith('group.') || !BUNDLE_RE.test(appGroup.slice('group.'.length))) {
  console.error(`Error: Invalid --app-group "${appGroup}". Expected "group.<reverse-dns>" (e.g. group.${bundleId}).`);
  process.exit(1);
}

function replaceOrFail(content, regex, replacement, label) {
  if (!regex.test(content)) {
    throw new Error(`Pattern not found while updating ${label}`);
  }
  return content.replace(regex, replacement);
}

const planned = [];

function queueUpdate(relPath, transform) {
  const fullPath = path.join(IOS_DIR, relPath);
  const original = fs.readFileSync(fullPath, 'utf8');
  const updated = transform(original);
  planned.push({ relPath, fullPath, changed: original !== updated, updated });
}

// 1. ios/project.yml
queueUpdate('project.yml', (src) => {
  let out = src;
  out = replaceOrFail(out, /^(\s*bundleIdPrefix:\s*).+$/m, `$1${bundlePrefix}`, 'project.yml bundleIdPrefix');
  out = replaceOrFail(
    out,
    /(LemmaApp:[\s\S]*?PRODUCT_BUNDLE_IDENTIFIER:\s*)([^\r\n]+)/,
    `$1${bundleId}`,
    'project.yml LemmaApp PRODUCT_BUNDLE_IDENTIFIER'
  );
  out = replaceOrFail(
    out,
    /(LemmaWidget:[\s\S]*?PRODUCT_BUNDLE_IDENTIFIER:\s*)([^\r\n]+)/,
    `$1${widgetBundleId}`,
    'project.yml LemmaWidget PRODUCT_BUNDLE_IDENTIFIER'
  );
  if (opts.teamId) {
    out = replaceOrFail(
      out,
      /^(\s*DEVELOPMENT_TEAM:\s*).*$/m,
      `$1"${opts.teamId}"`,
      'project.yml DEVELOPMENT_TEAM'
    );
  }
  return out;
});

// 2. ios/Shared/AppGroupStore.swift
queueUpdate('Shared/AppGroupStore.swift', (src) => {
  let out = src;
  out = replaceOrFail(
    out,
    /(static let appGroupID = ")[^"]+(")/,
    `$1${appGroup}$2`,
    'AppGroupStore.swift appGroupID'
  );
  out = out.replace(/(`group\.[^`]+`)/, `\`${appGroup}\``);
  return out;
});

// 3. ios/LemmaApp/LemmaApp.entitlements
queueUpdate('LemmaApp/LemmaApp.entitlements', (src) =>
  replaceOrFail(
    src,
    /(<key>com\.apple\.security\.application-groups<\/key>\s*<array>\s*<string>)[^<]+(<\/string>)/,
    `$1${appGroup}$2`,
    'LemmaApp.entitlements application-groups'
  )
);

// 4. ios/LemmaWidget/LemmaWidget.entitlements
queueUpdate('LemmaWidget/LemmaWidget.entitlements', (src) =>
  replaceOrFail(
    src,
    /(<key>com\.apple\.security\.application-groups<\/key>\s*<array>\s*<string>)[^<]+(<\/string>)/,
    `$1${appGroup}$2`,
    'LemmaWidget.entitlements application-groups'
  )
);

// 5. ios/LemmaApp/Info.plist
queueUpdate('LemmaApp/Info.plist', (src) =>
  replaceOrFail(
    src,
    /(<key>CFBundleURLName<\/key>\s*<string>)[^<]+(<\/string>)/,
    `$1${deeplinkName}$2`,
    'LemmaApp/Info.plist CFBundleURLName'
  )
);

// 6. ios/ExportOptions.plist
if (opts.teamId) {
  queueUpdate('ExportOptions.plist', (src) =>
    replaceOrFail(
      src,
      /(<key>teamID<\/key>\s*<string>)[^<]+(<\/string>)/,
      `$1${opts.teamId}$2`,
      'ExportOptions.plist teamID'
    )
  );
}

console.log(opts.dryRun ? '[DRY RUN] Planned iOS identifier updates:' : 'Applying iOS identifier updates:');
console.log(`  Main Bundle ID:   ${bundleId}`);
console.log(`  Widget Bundle ID: ${widgetBundleId}`);
console.log(`  App Group ID:     ${appGroup}`);
console.log(`  URL Type Name:    ${deeplinkName}`);
if (opts.teamId) {
  console.log(`  Apple Team ID:    ${opts.teamId}`);
}
console.log('');

for (const item of planned) {
  const status = item.changed ? (opts.dryRun ? 'WOULD UPDATE' : 'UPDATED') : 'UNCHANGED';
  if (!opts.dryRun && item.changed) {
    fs.writeFileSync(item.fullPath, item.updated, 'utf8');
  }
  console.log(`  [${status}] ios/${item.relPath}`);
}

if (bundleId === 'com.lemma.app') {
  console.warn('\nWarning: "com.lemma.app" is a placeholder identifier and may already be claimed in Apple Developer Portal.');
}
