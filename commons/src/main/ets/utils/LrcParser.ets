import { LyricLine } from '../model/Models';
export class LrcParser {
  static parse(lrc: string): LyricLine[] {
    const out: LyricLine[] = [];
    let offset = 0;
    const offsetMatch = lrc.match(/\[offset:([+-]?\d+)\]/i);
    if (offsetMatch) { offset = Number(offsetMatch[1]); }
    lrc.split(/\r?\n/).forEach((line: string) => {
      const text = line.replace(/\[[^\]]*\]/g, '').trim();
      if (!text) { return; }
      const pattern = /\[(\d+):(\d{2})(?:[.:](\d{1,3}))?\]/g;
      let match: RegExpExecArray | null = pattern.exec(line);
      while (match) {
        const fraction = match[3] ? Number('0.' + match[3]) * 1000 : 0;
        out.push({ timeMs: Math.max(0, Number(match[1]) * 60000 + Number(match[2]) * 1000 + fraction + offset), text: text });
        match = pattern.exec(line);
      }
    });
    return out.sort((a: LyricLine, b: LyricLine) => a.timeMs - b.timeMs);
  }
  static indexAt(lines: LyricLine[], ms: number): number {
    let low = 0; let high = lines.length - 1; let answer = -1;
    while (low <= high) { const mid = (low + high) >> 1; if (lines[mid].timeMs <= ms) { answer = mid; low = mid + 1; } else { high = mid - 1; } }
    return answer;
  }
}
export function formatTime(ms: number): string {
  const seconds = Math.floor(Math.max(0, ms) / 1000);
  return Math.floor(seconds / 60).toString().padStart(2, '0') + ':' + (seconds % 60).toString().padStart(2, '0');
}
