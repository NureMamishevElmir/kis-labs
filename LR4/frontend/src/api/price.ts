import { request } from "./http";
import type { PriceChangeRequest, PriceChangeResult } from "@/types/cinema";

const BASE_URL = import.meta.env.VITE_API_URL;
const PRICE_URL = `${BASE_URL}/api/v1/price`;

/** Викликає cinema_pkg.change_price на сервері. Збуджує ApiError з кодами E2020..E2025 / E2041. */
export const changePrice = (body: PriceChangeRequest): Promise<PriceChangeResult> =>
  request<PriceChangeResult>(`${PRICE_URL}/change`, {
    method: "POST",
    body: JSON.stringify(body),
  });
