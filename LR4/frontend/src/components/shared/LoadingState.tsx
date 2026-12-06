import { Loader2 } from "lucide-react";

const LoadingState = ({ text = "Завантаження…" }: { text?: string }) => (
  <div className="flex items-center gap-2 p-5 text-sm text-muted-foreground">
    <Loader2 className="h-4 w-4 animate-spin" />
    {text}
  </div>
);

export default LoadingState;
