import { request } from "./http";
import type { RentalRequest, RentalResult } from "@/types/cinema";

const BASE_URL = import.meta.env.VITE_API_URL;
const RENTAL_URL = `${BASE_URL}/api/v1/rental`;

export const getNextOrderNo = (): Promise<number> => request<number>(`${RENTAL_URL}/get/next-order-no`);

/** Викликає cinema_pkg.ins_rental на сервері. Збуджує ApiError з кодами E2020 / E2030 / E2041. */
export const createRental = (body: RentalRequest): Promise<RentalResult> =>
  request<RentalResult>(`${RENTAL_URL}/create`, {
    method: "POST",
    body: JSON.stringify(body),
  });
