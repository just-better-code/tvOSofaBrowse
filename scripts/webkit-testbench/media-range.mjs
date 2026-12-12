// Send a fixed fixture with byte ranges; both WebKit and VLC may request a partial file.
export function serveMediaRange(request, response, bytes, type) {
    const match = /^bytes=(\d*)-(\d*)$/.exec(request.headers.range || '');
    let start = 0;
    let end = bytes.length - 1;
    if (match) {
        if (match[1]) {
            start = Number(match[1]);
            if (match[2]) end = Math.min(end, Number(match[2]));
        } else {
            start = Math.max(0, bytes.length - Number(match[2]));
        }
        if (start >= bytes.length || start > end) {
            response.writeHead(416, { 'content-range': `bytes */${bytes.length}` });
            response.end();
            return;
        }
    }
    response.writeHead(match ? 206 : 200, {
        'content-type': type,
        'accept-ranges': 'bytes',
        'content-length': end - start + 1,
        ...(match ? { 'content-range': `bytes ${start}-${end}/${bytes.length}` } : {}),
    });
    response.end(request.method === 'HEAD' ? undefined : bytes.subarray(start, end + 1));
}
