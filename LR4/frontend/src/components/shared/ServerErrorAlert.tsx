import { Bug, ShieldAlert } from "lucide-react";

import { ApiError } from "@/api/http";
import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Badge } from "@/components/ui/badge";

/**
 * Показує помилку, отриману від сервера. Користувацькі виключення PostgreSQL (SQLSTATE E20xx)
 * показуються червоним повідомленням «виключення сервера»; інші помилки СУБД і мережі – як системна помилка.
 */
const ServerErrorAlert = ({ error }: { error: unknown }) => {
  if (!(error instanceof ApiError)) {
    return (
      <Alert variant="destructive">
        <Bug />
        <AlertTitle>Помилка</AlertTitle>
        <AlertDescription>{String(error)}</AlertDescription>
      </Alert>
    );
  }

  const { details } = error;

  if (error.isServerException) {
    return (
      <Alert variant="destructive" data-testid="server-exception">
        <ShieldAlert />
        <div>
          <div className="mb-1 text-xs font-semibold uppercase tracking-wide opacity-70">
            Виключення сервера (користувацьке)
          </div>
          <AlertTitle className="flex flex-wrap items-center gap-2 text-base">
            {details.title ?? "Помилка сервера"}
            {details.sqlState && <Badge variant="destructive">{details.sqlState}</Badge>}
            {details.exceptionName && (
              <Badge variant="outline" className="border-destructive/40 font-mono font-normal text-destructive">
                {details.exceptionName}
              </Badge>
            )}
          </AlertTitle>
          <AlertDescription className="space-y-1 text-foreground">
            <p>
              Повідомлення сервера: <strong>«{details.message}»</strong>
            </p>
            {details.hint && <p className="text-muted-foreground">{details.hint}</p>}
            <p className="text-xs text-muted-foreground">
              HTTP {error.status} · процедура завершилась помилкою, дані не змінено.
            </p>
          </AlertDescription>
        </div>
      </Alert>
    );
  }

  return (
    <Alert className="border-slate-400 bg-slate-50" data-testid="system-error">
      <Bug />
      <div>
        <div className="mb-1 text-xs font-semibold uppercase tracking-wide opacity-70">
          {details.kind === "validation" ? "Перевірка даних" : "Системна помилка"}
        </div>
        <AlertTitle className="flex flex-wrap items-center gap-2 text-base">
          {details.title ?? "Помилка"}
          <Badge variant="secondary">{details.sqlState ?? `HTTP ${error.status || "—"}`}</Badge>
        </AlertTitle>
        <AlertDescription className="space-y-1">
          <p className="font-mono text-xs">{details.message}</p>
          {details.hint && <p className="text-muted-foreground">{details.hint}</p>}
        </AlertDescription>
      </div>
    </Alert>
  );
};

export default ServerErrorAlert;
