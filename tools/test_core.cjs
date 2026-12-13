// Executes the actual ArkTS utility sources through TypeScript's transpiler.
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const ts = require(process.env.CLOUD_TS_PATH || 'D:/DevEco Studio/tools/hvigor/hvigor/node_modules/typescript');
const root = path.resolve(__dirname, '..');
let passed = 0;
function load(file) {
  const source = fs.readFileSync(path.join(root, file), 'utf8');
  const output = ts.transpileModule(source, { compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 } }).outputText;
  const context = { exports: {}, console, Date, require(name) { throw new Error('Unexpected test import ' + name); } };
  vm.runInNewContext(output, context, { filename: file });
  return context.exports;
}
function check(name, test) { test(); ++passed; console.log('PASS ' + name); }
const { LrcParser, formatTime } = load('commons/src/main/ets/utils/LrcParser.ets');
check('empty input and position before first timestamp', () => {
  assert.equal(LrcParser.parse('').length, 0);
  assert.equal(LrcParser.indexAt([], 0), -1);
  assert.equal(LrcParser.indexAt(LrcParser.parse('[00:04]hello'), 0), -1);
});
check('fractional seconds and timestamps without fraction', () => {
  const lines = LrcParser.parse('[00:02.1]a\n[00:03.12]b\n[01:04.123]c\n[00:01]d');
  assert.deepEqual(Array.from(lines, line => line.timeMs), [1000, 2100, 3120, 64123]);
});
check('multiple timestamps, metadata, CRLF and offset', () => {
  const lines = LrcParser.parse('[ar:artist]\r\n[offset:-200]\r\n[00:01.00][00:03.00]refrain\r\n[00:04.00]');
  assert.deepEqual(Array.from(lines, line => line.timeMs), [800, 2800]);
  assert.equal(lines[1].text, 'refrain');
});
check('binary search boundaries and seek backwards', () => {
  const lines = LrcParser.parse('[00:01]a\n[00:05]b\n[00:10]c');
  for (const [ms, expected] of [[999,-1],[1000,0],[4999,0],[5000,1],[999999,2],[1200,0]]) assert.equal(LrcParser.indexAt(lines, ms), expected);
});
check('time display clamps negative input', () => { assert.equal(formatTime(-400), '00:00'); assert.equal(formatTime(64123), '01:04'); });
const { MusicDataSource } = load('commons/src/main/ets/utils/MusicDataSource.ets');
check('240 records notify listeners once and unregister correctly', () => {
  const source = new MusicDataSource(); let reloads = 0;
  const listener = { onDataReloaded() { ++reloads; } };
  source.registerDataChangeListener(listener); source.registerDataChangeListener(listener);
  source.reset(Array.from({ length: 240 }, (_, i) => ({ id: i + 1 })));
  assert.equal(source.totalCount(), 240); assert.equal(source.getData(239).id, 240); assert.equal(reloads, 1);
  source.unregisterDataChangeListener(listener); source.reset([]); assert.equal(reloads, 1);
});
const { DemoData } = load('commons/src/main/ets/service/DemoData.ets');
check('all ten audio assets are valid PCM WAV files with exact declared duration', () => {
  const songs = DemoData.originals(); assert.equal(songs.length, 10);
  for (const song of songs) {
    const bytes = fs.readFileSync(path.join(root, 'commons/src/main/resources/rawfile', song.playUrl));
    assert.equal(bytes.subarray(0,4).toString(), 'RIFF'); assert.equal(bytes.subarray(8,12).toString(), 'WAVE');
    const duration = bytes.readUInt32LE(40) / bytes.readUInt32LE(28) * 1000;
    assert.equal(duration, song.duration);
    assert.ok(LrcParser.parse(song.lrc).every(line => line.timeMs < duration));
    assert.ok(fs.existsSync(path.join(root, 'commons/src/main/resources/rawfile', song.coverUrl)));
  }
});
check('offline catalog, covers and banner destinations are consistent', () => {
  const home = DemoData.home();
  const ids = new Set(home.daily.map(song => song.id));
  assert.equal(ids.size, 10);
  assert.equal(home.playlists.length, 6);
  for (const list of home.playlists) {
    assert.equal(list.songs.length, 10);
    assert.ok(list.songs.every(song => ids.has(song.id)));
  }
  for (const banner of home.banners) {
    assert.ok(home.playlists.some(list => list.id === banner.targetId));
    assert.ok(fs.existsSync(path.join(root, 'commons/src/main/resources/rawfile', banner.coverUrl)));
  }
});
console.log(`${passed} core tests passed`);
