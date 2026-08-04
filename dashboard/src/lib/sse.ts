export class HermesSseParser {
  private buffer = ''
  push(chunk: string): { text: string[]; error?: string } {
    this.buffer += chunk
    const events = this.buffer.split(/\r?\n\r?\n/); this.buffer = events.pop() ?? ''
    return this.read(events)
  }
  finish() { const event = this.buffer ? [this.buffer] : []; this.buffer = ''; return this.read(event) }
  private read(events: string[]) {
    const text: string[] = []
    for (const event of events) {
      const payload = event.split(/\r?\n/).filter((line) => line.startsWith('data:')).map((line) => line.slice(5).trimStart()).join('\n')
      if (!payload || payload === '[DONE]') continue
      try { const frame = JSON.parse(payload) as { choices?: Array<{ delta?: { content?: string } }>; error?: { message?: string } }; const content = frame.choices?.[0]?.delta?.content; if (typeof content === 'string') text.push(content); if (frame.error?.message) return { text, error: 'Caroline could not complete this response.' } } catch { return { text, error: 'Caroline sent an invalid response.' } }
    }
    return { text }
  }
}
