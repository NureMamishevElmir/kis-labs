import { request } from "./http";
import type { CountFilms, GenreStudios, LessThanAvg } from "@/types/cinema";

const BASE_URL = import.meta.env.VITE_API_URL;
const ANALYTICS_URL = `${BASE_URL}/api/v1/analytics`;

/** cinema_pkg.genre_studios() */
export const getGenreStudios = (genre: string): Promise<GenreStudios> =>
  request<GenreStudios>(`${ANALYTICS_URL}/get/genre-studios?genre=${encodeURIComponent(genre)}`);

/** cinema_pkg.less_than_avg() */
export const getLessThanAvg = (): Promise<LessThanAvg> => request<LessThanAvg>(`${ANALYTICS_URL}/get/less-than-avg`);

/** cinema_pkg.count_films() */
export const countFilms = (price: number): Promise<CountFilms> =>
  request<CountFilms>(`${ANALYTICS_URL}/get/count-films?price=${price}`);
