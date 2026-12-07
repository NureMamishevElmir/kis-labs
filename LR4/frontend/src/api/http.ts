import type { ResponseWithData, ServerErrorData } from "@/types/api";

/** Помилка рівня api; містить код і текст повідомлення сервера (наприклад, E2021 «Негативна ціна»). */
export class ApiError extends Error {
  readonly status: number;
  readonly details: ServerErrorData;

  constructor(status: number, details: ServerErrorData) {
    super(details.message);
    this.name = "ApiError";
    this.status = status;
    this.details = details;
  }

  /** Користувацьке виключення, збуджене на сервері БД (RAISE EXCEPTION … USING ERRCODE = 'E20xx'). */
  get isServerException() {
    return this.details.kind === "server-exception";
  }
}

const getHeaders = (): HeadersInit => ({
  "Content-Type": "application/json",
  Accept: "application/json",
});

/** Виконує запит і розгортає ResponseWithData<T>; у разі помилки збуджує ApiError. */
export const request = async <T>(url: string, init?: RequestInit): Promise<T> => {
  let response: Response;
  try {
    response = await fetch(url, { ...init, headers: { ...getHeaders(), ...init?.headers } });
  } catch {
    throw new ApiError(0, {
      code: 0,
      sqlState: null,
      kind: "network",
      message: "Сервер API недоступний. Перевірте, що backend запущено на " + import.meta.env.VITE_API_URL,
      title: "Немає з'єднання з сервером",
      hint: null,
      exceptionName: null,
    });
  }

  const result = (await response.json().catch(() => null)) as ResponseWithData<T | ServerErrorData> | null;

  if (!response.ok || !result || !result.isSuccess) {
    const details = (result?.data as ServerErrorData | null) ?? {
      code: result?.errorCode ?? response.status,
      sqlState: null,
      kind: "internal",
      message: result?.infoMessage ?? "Request failed: " + response.status,
      title: "Помилка запиту",
      hint: null,
      exceptionName: null,
    };
    throw new ApiError(response.status, details);
  }

  return result.data as T;
};
