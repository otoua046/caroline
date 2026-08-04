import { existsSync, readdirSync, readFileSync } from 'node:fs'
import { join } from 'node:path'

function files(root) { return readdirSync(root, { withFileTypes: true }).flatMap((entry) => entry.isDirectory() ? files(join(root, entry.name)) : [join(root, entry.name)]) }
function assertSafe(root) { const prohibited = [/HERMES_API_KEY/, /HERMES_API_URL/, /SUPABASE_SECRET_KEY/, /service_role/, /sb_secret/]; for (const file of files(root)) { if (!/\.(js|mjs)$/.test(file)) continue; const source = readFileSync(file, 'utf8'); for (const pattern of prohibited) if (pattern.test(source)) throw new Error(`Forbidden server identifier in browser asset: ${file}`) } }
const assets = join(process.cwd(), '.next/static')
if (!existsSync(assets)) throw new Error('Build assets are missing; run npm run build before the static scan.')
assertSafe(assets)
console.log('Browser asset static scan passed.')
