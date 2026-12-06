export interface Genre {
  id: number;
  name: string;
  info: string | null;
  filmsCount: number;
}

export interface Film {
  id: number;
  genreId: number;
  genreName: string | null;
  title: string;
  price: number;
  licenses: number;
  studio: string | null;
  description: string | null;
  year: string | null;
  director: string | null;
  imdb: string | null;
  quality: string | null;
  rentalsCount: number;
  rentedQuantity: number;
}

export interface Rental {
  id: number;
  orderNo: number;
  filmId: number;
  rentDate: string;
  quantity: number;
  filmPrice: number;
  total: number;
}

export interface Editor {
  id: number;
  fullName: string;
  email: string | null;
  genreId: number;
  information: string | null;
}

export interface RentalRequest {
  orderNo: number;
  filmId: number;
  quantity: number;
  rentDate?: string | null;
}

export interface RentalResult {
  orderNo: number;
  filmId: number;
  filmTitle: string;
  quantity: number;
  licensesBefore: number;
  licensesAfter: number;
  rolledBack: boolean;
}

export interface PriceChangeRequest {
  filmId: number;
  delta: number;
}

export interface PriceChangeResult {
  filmId: number;
  filmTitle: string;
  oldPrice: number;
  newPrice: number;
  rolledBack: boolean;
}

export interface GenreStudios {
  genre: string;
  studios: string | null;
  studioList: string[];
}

export interface LessThanAvg {
  count: number;
  averagePrice: number;
}

export interface CountFilms {
  price: number;
  count: number;
  films: Film[];
}
