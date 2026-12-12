import { writeFile } from 'node:fs/promises';
import { productionBridge } from '../webkit-testbench/production-bridge.mjs';

const bridge = await productionBridge({ secret: '__IPAD_WEBKIT_LAB_SECRET__', token: '__IPAD_WEBKIT_LAB_TOKEN__' });
await writeFile(process.argv[2], `// Production bridge SHA-256: ${bridge.sha256}\n${bridge.content}`);
