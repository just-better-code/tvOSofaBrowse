import {access, mkdir, readFile, rename, writeFile} from 'node:fs/promises';
import path from 'node:path';
import {setTimeout as delay} from 'node:timers/promises';
import {DesktopVLC} from '../webkit-testbench/desktop-vlc.mjs';
import {referrer} from '../webkit-testbench/native-host.mjs';

process.umask(0o077);
const directory = process.argv[2];
await mkdir(directory, {recursive: true, mode: 0o700});

let running = true;
let session;
for (const signal of ['SIGINT', 'SIGTERM', 'SIGHUP']) process.on(signal, () => { running = false; });

function httpURL(value) {
    const url = new URL(value);
    if (!['http:', 'https:'].includes(url.protocol) || url.username || url.password) {
        throw new Error('invalid-media-url');
    }
    return url.href;
}

async function readRequest() {
    try {
        return JSON.parse(await readFile(path.join(directory, 'request.json'), 'utf8'));
    } catch (error) {
        if (error.code !== 'ENOENT') throw error;
        await access(directory);
        return null;
    }
}

async function publishStatus(now) {
    const status = {id: now.id, state: now.state, timeMs: now.timeMs, ready: now.ready};
    const staging = path.join(directory, 'status.tmp');
    await writeFile(staging, JSON.stringify(status));
    await rename(staging, path.join(directory, 'status.json'));
}

async function start(request) {
    const now = {id: request.id, state: 'opening', timeMs: 0, ready: false};
    try {
        const url = httpURL(request.url);
        const documentURL = httpURL(request.documentURL);
        if (!Number.isFinite(request.time) || request.time < 0 || typeof request.userAgent !== 'string') {
            throw new Error('invalid-media-context');
        }
        now.timeMs = request.time * 1000;
        now.decoder = await DesktopVLC.open({
            url, currentTime: request.time, duration: request.duration,
            userAgent: request.userAgent, referrer: referrer(documentURL, url, request.referrerPolicy),
            output: 'window', logPath: path.join(directory, `${now.id}.vlc.private.log`),
        }, (event) => {
            if (event === 'desktop-started' || event === 'desktop-error') console.log(event);
        });
        now.decoder.onClosed = (result) => {
            now.timeMs = result.timeMs;
            const nearEnd = result.nearEnd || (result.lengthMs > 0 && result.lengthMs - result.timeMs <= 2000);
            now.state = now.ready ? (nearEnd && result.code === 0 ? 'ended' : 'closed') : 'failed';
        };
        now.decoder.ready.then(({timeMs}) => {
            now.timeMs = timeMs;
            now.ready = true;
            now.state = 'playing';
        }).catch(() => {});
        await now.decoder.started;
    } catch {
        now.state = 'failed';
    }
    return now;
}

try {
    while (running) {
        const request = await readRequest();
        if (request && /^[a-f0-9-]{36}$/i.test(request.id)) {
            if (request.action === 'start' && session?.id !== request.id) {
                await session?.decoder?.stop();
                session = await start(request);
            } else if (request.action === 'stop' && session?.id === request.id && session.state !== 'stopped') {
                await session.decoder?.stop();
                session.state = 'stopped';
            }
        }
        if (session) {
            if (session.state === 'playing') session.timeMs = (await session.decoder.status()).timeMs;
            await publishStatus(session);
        }
        await delay(150);
    }
} catch (error) {
    if (error.code !== 'ENOENT') throw error;
    console.log('Simulator app container no longer exists; restart the companion for the new installation.');
} finally {
    await session?.decoder?.stop();
}
