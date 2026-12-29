// Скриншот страницы локального сайта в headless Chromium.
// node screenshot.mjs /путь/ out.png [ширина=390] [высота=844] [css-селектор]
// С селектором прокручивает к первому совпадению; если его нет — ошибка.
// BASE_URL — адрес сайта (по умолчанию http://<имя текущей папки>),
// HIDE — CSS-селекторы попапов, которые нужно скрыть, COOKIES — "имя=значение; имя2=значение2".
import { spawn } from 'node:child_process';
import { mkdtempSync, rmSync, writeFileSync, readFileSync, existsSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { basename, join } from 'node:path';

const [path = '/', out = 'shot.png', width = '390', height = '844', selector] = process.argv.slice(2);
const base = process.env.BASE_URL || `http://${basename(process.cwd())}`;
const url = new URL(path, base).href;
const sleep = ms => new Promise(r => setTimeout(r, ms));
const profile = mkdtempSync(join(tmpdir(), 'site-shot-'));
const chrome = spawn('chromium', ['--headless=new', '--disable-gpu', '--hide-scrollbars',
	'--remote-debugging-port=0', `--user-data-dir=${profile}`, 'about:blank'], { stdio: 'ignore' });
const watchdog = setTimeout(() => { console.error('таймаут 50 с'); finish(1); }, 50000);

async function finish(code) {
	clearTimeout(watchdog);
	const gone = new Promise(r => chrome.once('exit', r));
	chrome.kill();
	await Promise.race([gone, sleep(3000)]);
	try { rmSync(profile, { recursive: true, force: true, maxRetries: 5 }); } catch {}
	process.exit(code);
}

try {
	const portFile = join(profile, 'DevToolsActivePort');
	while (!existsSync(portFile) || !readFileSync(portFile, 'utf8').includes('\n')) await sleep(100);
	const port = readFileSync(portFile, 'utf8').split('\n')[0];
	const tab = (await (await fetch(`http://127.0.0.1:${port}/json`)).json()).find(t => t.type === 'page');
	const ws = new WebSocket(tab.webSocketDebuggerUrl);
	await new Promise((ok, no) => { ws.onopen = ok; ws.onerror = no; });
	let id = 0;
	const waiting = new Map();
	let loaded;
	const load = new Promise(r => (loaded = r));
	ws.onmessage = e => {
		const m = JSON.parse(e.data);
		if (m.id) { waiting.get(m.id)(m); waiting.delete(m.id); }
		else if (m.method === 'Page.loadEventFired') loaded();
	};
	const send = (method, params = {}) => new Promise((ok, no) => {
		waiting.set(++id, m => (m.error ? no(new Error(m.error.message)) : ok(m.result)));
		ws.send(JSON.stringify({ id, method, params }));
	});
	const w = Number(width), h = Number(height);
	await send('Page.enable');
	await send('Network.enable');
	await send('Emulation.setDeviceMetricsOverride', { width: w, height: h, deviceScaleFactor: 1, mobile: w < 768 });
	for (const pair of (process.env.COOKIES || '').split(';').map(c => c.trim()).filter(Boolean)) {
		const i = pair.indexOf('=');
		await send('Network.setCookie', { name: pair.slice(0, i), value: pair.slice(i + 1), url: base });
	}
	const nav = await send('Page.navigate', { url });
	if (nav.errorText) throw new Error(nav.errorText);
	// Внешние счётчики могут держать load, поэтому ждём не дольше 15 с
	await Promise.race([load, sleep(15000)]);
	const { result } = await send('Runtime.evaluate', { returnByValue: true, expression: `(() => {
		const hide = ${JSON.stringify(process.env.HIDE ?? '')};
		if (hide) {
			const s = document.createElement('style');
			s.textContent = hide + '{display:none!important}';
			document.head.append(s);
		}
		const sel = ${JSON.stringify(selector ?? null)};
		if (!sel) return true;
		const el = document.querySelector(sel);
		if (el) el.scrollIntoView({ block: 'center' });
		return !!el;
	})()` });
	if (!result.value) throw new Error(`селектор не найден: ${selector}`);
	await sleep(1500);
	const { data } = await send('Page.captureScreenshot', { format: 'png' });
	writeFileSync(out, Buffer.from(data, 'base64'));
	console.log(out);
	await finish(0);
} catch (e) {
	console.error('ошибка:', e.message);
	await finish(1);
}
