// Minimal Server-Sent Events parser for fetch + ReadableStream.
// Calls onEvent({event, data}) for each "event:/data:" pair.
export async function readSSE(
  response: Response,
  onEvent: (evt: { event: string; data: any }) => void,
  onError?: (err: Error) => void
): Promise<void> {
  if (!response.ok || !response.body) {
    onError?.(new Error(`SSE stream HTTP ${response.status}`));
    return;
  }
  const reader = response.body.getReader();
  const decoder = new TextDecoder("utf-8");
  let buf = "";
  let event = "message";

  try {
    while (true) {
      const { value, done } = await reader.read();
      if (done) break;
      buf += decoder.decode(value, { stream: true });

      let idx;
      while ((idx = buf.indexOf("\n\n")) !== -1) {
        const block = buf.slice(0, idx);
        buf = buf.slice(idx + 2);

        let eventName = event;
        let dataStr = "";
        for (const rawLine of block.split("\n")) {
          if (rawLine.startsWith("event:"))      eventName = rawLine.slice(6).trim();
          else if (rawLine.startsWith("data:"))  dataStr += rawLine.slice(5).trim();
        }
        if (!dataStr) continue;
        let data: any = dataStr;
        try { data = JSON.parse(dataStr); } catch { /* leave as string */ }
        onEvent({ event: eventName, data });
      }
    }
  } catch (e) {
    onError?.(e instanceof Error ? e : new Error(String(e)));
  }
}
