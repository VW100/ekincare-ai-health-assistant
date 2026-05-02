import { useEffect, useRef, useState } from "react";
import { Send, Loader2, ImagePlus, X } from "lucide-react";
import ChatMessage from "./ChatMessage";
import type { ChatMessageDto } from "@/types/health";

interface Props {
  messages: ChatMessageDto[];
  onSend: (text: string) => void;
  onSendImage?: (file: File, caption: string) => void;
  busy: boolean;
}

export default function ChatInterface({ messages, onSend, onSendImage, busy }: Props) {
  const [text, setText] = useState("");
  const [image, setImage] = useState<File | null>(null);
  const [imagePreview, setImagePreview] = useState<string | null>(null);
  const fileRef = useRef<HTMLInputElement>(null);
  const scrollRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    scrollRef.current?.scrollTo({ top: scrollRef.current.scrollHeight, behavior: "smooth" });
  }, [messages.length, busy, messages[messages.length - 1]?.content?.length]);

  const submit = () => {
    if (busy) return;
    if (image && onSendImage) {
      onSendImage(image, text);
      setImage(null);
      if (imagePreview) URL.revokeObjectURL(imagePreview);
      setImagePreview(null);
      setText("");
      return;
    }
    if (!text.trim()) return;
    onSend(text);
    setText("");
  };

  const onFile = (e: React.ChangeEvent<HTMLInputElement>) => {
    const f = e.target.files?.[0];
    if (!f) return;
    setImage(f);
    setImagePreview(URL.createObjectURL(f));
  };

  const clearImage = () => {
    setImage(null);
    if (imagePreview) URL.revokeObjectURL(imagePreview);
    setImagePreview(null);
    if (fileRef.current) fileRef.current.value = "";
  };

  return (
    <div className="ek-card overflow-hidden">
      <div ref={scrollRef} className="px-3 py-3 space-y-3 max-h-[340px] overflow-y-auto bg-ek-bg">
        {messages.map((m, i) => (
          <ChatMessage key={i} role={m.role} content={m.content}
                       suggested_actions={m.suggested_actions} attachment={m.attachment} />
        ))}
        {busy && (
          <div className="flex items-center gap-2 text-ek-muted text-xs px-1">
            <Loader2 size={12} className="animate-spin" /> Thinking…
          </div>
        )}
      </div>

      {imagePreview && (
        <div className="border-t border-ek-border p-2 bg-ek-bg flex items-center gap-2">
          <img src={imagePreview} alt="preview" className="w-12 h-12 rounded-lg object-cover" />
          <div className="flex-1 text-xs text-ek-muted truncate">{image?.name}</div>
          <button onClick={clearImage} className="w-6 h-6 rounded-full bg-white border border-ek-border flex items-center justify-center">
            <X size={12} />
          </button>
        </div>
      )}

      <div className="border-t border-ek-border p-2 bg-white flex items-center gap-2">
        {onSendImage && (
          <>
            <input ref={fileRef} type="file" accept="image/*" capture="environment"
                   className="hidden" onChange={onFile} />
            <button
              onClick={() => fileRef.current?.click()}
              className="w-9 h-9 rounded-full bg-ek-bg flex items-center justify-center text-ek-muted"
              title="Attach a photo (meal or report)"
            >
              <ImagePlus size={16} />
            </button>
          </>
        )}
        <input
          value={text}
          onChange={e => setText(e.target.value)}
          onKeyDown={e => e.key === "Enter" && submit()}
          placeholder={image ? "Add a note (optional)…" : "Ask anything about your report…"}
          className="flex-1 bg-ek-bg rounded-full px-4 py-2 text-sm outline-none focus:ring-2 focus:ring-brand-500/30"
        />
        <button
          onClick={submit}
          disabled={busy || (!image && !text.trim())}
          className="w-9 h-9 rounded-full bg-brand-600 text-white flex items-center justify-center disabled:opacity-40"
        >
          <Send size={16} />
        </button>
      </div>
    </div>
  );
}
