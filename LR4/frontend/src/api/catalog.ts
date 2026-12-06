import { request } from "./http";
import type { Editor, Film, Genre, Rental } from "@/types/cinema";

const BASE_URL = import.meta.env.VITE_API_URL;
const CATALOG_URL = `${BASE_URL}/api/v1/catalog`;

export const getGenres = (): Promise<Genre[]> => request<Genre[]>(`${CATALOG_URL}/get/genres`);

export const getFilms = (): Promise<Film[]> => request<Film[]>(`${CATALOG_URL}/get/films`);

export const getFilmsByGenre = (genreId: number): Promise<Film[]> =>
  request<Film[]>(`${CATALOG_URL}/get/films-by-genre?genreId=${genreId}`);

export const getRentalsByFilm = (filmId: number): Promise<Rental[]> =>
  request<Rental[]>(`${CATALOG_URL}/get/rentals-by-film?filmId=${filmId}`);

export const getEditorsByGenre = (genreId: number): Promise<Editor[]> =>
  request<Editor[]>(`${CATALOG_URL}/get/editors-by-genre?genreId=${genreId}`);
