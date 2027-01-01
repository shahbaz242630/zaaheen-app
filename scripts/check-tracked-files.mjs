#!/usr/bin/env node
// This repository is public and holds code only. Fails when git tracks an
// internal document, a secret file or a key, whatever .gitignore says.
import { execFileSync } from 'node:child_process';
import { pathToFileURL } from 'node:url';

const PUBLIC_DOCUMENTS = new Set(['README.md', 'SECURITY.md', 'LICENSE', '.github/pull_request_template.md']);

const FORBIDDEN = [
  [/^documents(\/|$)/i, 'internal documents stay on the local machine'],
  [/\.(md|mdx|docx?|pdf|xlsx?|csv|pptx?|rtf|odt)$/i, 'documents stay on the local machine'],
  [/(^|\/)\.env(\.(?!example$)[^/]*)?$/i, 'environment files hold secrets'],
  [/(^|\/)\.dev\.vars/i, 'Worker secrets file'],
  [/\.(pem|key|p8|p12|pfx|jks|keystore|mobileprovision|cer)$/i, 'key or certificate'],
  [
    /(^|\/)(google-services\.json|googleservice-info\.plist|credentials\.json|.*service-account.*\.json)$/i,
    'credentials',
  ],
  [/\.(sqlite3?|db|dump|bak)$/i, 'database copy'],
];

export function findForbidden(paths) {
  return paths.flatMap((path) => {
    if (PUBLIC_DOCUMENTS.has(path)) return [];
    const rule = FORBIDDEN.find(([pattern]) => pattern.test(path));
    return rule ? [{ path, reason: rule[1] }] : [];
  });
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const tracked = execFileSync('git', ['ls-files', '-z'], { encoding: 'utf8' }).split('\0').filter(Boolean);
  const found = findForbidden(tracked);
  for (const { path, reason } of found) console.error(`Blocked: ${path} (${reason})`);
  if (found.length > 0) process.exit(1);
  console.log(`Tracked files check passed (${tracked.length} files).`);
}
