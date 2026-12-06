/** Shape of the backend ResponseWithData<T> (Contracts.Http.Response). */
export interface ResponseWithData<T> {
  data: T | null;
  infoMessage: string | null;
  isSuccess: boolean;
  errorCode: number | null;
}

export type ServerErrorKind = "server-exception" | "database" | "validation" | "internal" | "network";

/** Error details in ResponseWithData.data of a failed request (ServerErrorDataExchange). */
export interface ServerErrorData {
  code: number;
  sqlState: string | null;
  kind: ServerErrorKind;
  message: string;
  title: string | null;
  hint: string | null;
  exceptionName: string | null;
}
