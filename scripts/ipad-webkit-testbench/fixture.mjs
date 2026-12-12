import http from 'node:http';
import {readFile} from 'node:fs/promises';
import {serveMediaRange} from '../webkit-testbench/media-range.mjs';

const media = await readFile(process.argv[2]);
const port = Number(process.argv[3]);

// The embed and player use separate origins. This service only serves the fixture.
const leaf = `<!doctype html><meta name="viewport" content="width=device-width, initial-scale=1">
<style>body{margin:0;background:#1b1b1d;color:white}video{width:100%;max-height:65vh}</style>
<video controls playsinline muted preload="auto" src="/fixture.mp4"></video>
<script>
    const video = document.querySelector('video');
    const report = event => {
        window.webkit?.messageHandlers?.ipadLabFixture?.postMessage({event,
            source: video.currentSrc, time: video.currentTime, paused: video.paused,
        });
    };
    video.addEventListener('seeked', () => report('seeked'));
    const checkAdvance = () => {
        if (!video.paused && video.videoWidth > 0 && video.currentTime >= 3) {
            report('advance');
            video.removeEventListener('timeupdate', checkAdvance);
        }
    };
    video.addEventListener('timeupdate', checkAdvance);
    video.addEventListener('loadedmetadata', () => {
        video.currentTime = 2;
        video.play().catch(() => {});
    }, {once: true});
</script>`;

function serveLeaf(request, response) {
    if (request.method !== 'GET' && request.method !== 'HEAD') {
        response.writeHead(405, {allow: 'GET, HEAD'}).end();
        return;
    }
    if (request.url === '/fixture.mp4') {
        const agent = request.headers['user-agent'] || '';
        const client = agent === 'tvOSofaBrowse-iPad-Lab' ? 'MobileVLCKit' :
            /WebKit|AppleCoreMedia/.test(agent) ? 'WebKit' : 'other client';
        console.log(`${request.method} fixture.mp4 (${client})`);
        serveMediaRange(request, response, media, 'video/mp4');
        return;
    }
    const exists = request.url === '/leaf';
    response.writeHead(exists ? 200 : 404, {'content-type': 'text/html; charset=utf-8'});
    response.end(exists && request.method !== 'HEAD' ? leaf : undefined);
}

const leafServer = http.createServer(serveLeaf);
leafServer.listen(0, '127.0.0.1', () => {
    const page = `<!doctype html><meta name="viewport" content="width=device-width, initial-scale=1">
        <h1>Cross-origin video fixture</h1>
        <iframe title="Fixture video" width="100%" height="360" allow="autoplay; fullscreen"
            src="http://127.0.0.1:${leafServer.address().port}/leaf"></iframe>`;
    const server = http.createServer((request, response) => {
        const exists = request.url === '/top';
        response.writeHead(exists ? 200 : 404, {'content-type': 'text/html; charset=utf-8'});
        response.end(exists && request.method !== 'HEAD' ? page : undefined);
    });
    server.listen(port, '127.0.0.1', () => console.log(`http://127.0.0.1:${server.address().port}/top`));
});
