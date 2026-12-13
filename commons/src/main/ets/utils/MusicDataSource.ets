import { Song } from '../model/Models';
export class MusicDataSource implements IDataSource {
  private data: Song[] = [];
  private listeners: DataChangeListener[] = [];
  totalCount(): number { return this.data.length; }
  getData(index: number): Song { return this.data[index]; }
  registerDataChangeListener(listener: DataChangeListener): void { if (!this.listeners.includes(listener)) { this.listeners.push(listener); } }
  unregisterDataChangeListener(listener: DataChangeListener): void { const index = this.listeners.indexOf(listener); if (index >= 0) { this.listeners.splice(index, 1); } }
  reset(data: Song[]): void { this.data = data; this.listeners.forEach((listener: DataChangeListener) => listener.onDataReloaded()); }
}
