import { readFile } from 'node:fs/promises';
import { createHash, randomUUID } from 'node:crypto';
import { fileURLToPath } from 'node:url';
import vm from 'node:vm';

export const projectRoot = fileURLToPath(new URL('../../', import.meta.url));

// Generate this from the checkout, rather than maintaining another app bridge.
export async function productionBridge({ secret = randomUUID(), token = randomUUID() } = {}) {
    const source = await readFile(new URL('../../_Project/Browser/BrowserWebView.m', import.meta.url), 'utf8');
    const media = await readFile(new URL('../../_Project/Browser/BrowserFullscreenMediaBridge.js', import.meta.url), 'utf8');
    const functionStart = source.indexOf('static NSString *BrowserFrameClickBridgeScript(');
    const start = source.indexOf('return [NSString stringWithFormat:', functionStart);
    const end = source.indexOf(', secret, nativeToken, mediaBridge', start);
    if (functionStart < 0 || start < 0 || end < 0) throw new Error('Bridge template changed; update the extractor.');
    const strings = source.slice(start, end).match(/@?"(?:\\.|[^"\\])*"/g);
    const template = strings.map(value => JSON.parse(value.replace(/^@/, ''))).join('');
    const parts = template.split('%@');
    if (parts.length !== 4 || /%(?:@|[0-9.]*[sdfiu])/.test(parts.join(''))) {
        throw new Error('Unexpected Objective-C bridge format; refusing partial injection.');
    }
    const content = parts[0] + secret + parts[1] + token + parts[2] + media + parts[3];
    new vm.Script(content, { filename: 'production-bridge.js' });
    return { content, sha256: createHash('sha256').update(template + media).digest('hex') };
}
