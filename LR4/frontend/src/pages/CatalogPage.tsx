import { useEffect } from "react";
import { Link, useSearchParams } from "react-router-dom";
import { useQuery } from "@tanstack/react-query";
import { Mail, PlusCircle, Receipt, Tags, UserRound, Video } from "lucide-react";

import { getEditorsByGenre, getFilmsByGenre, getGenres, getRentalsByFilm } from "@/api/catalog";
import LoadingState from "@/components/shared/LoadingState";
import PageHeader from "@/components/shared/PageHeader";
import ServerErrorAlert from "@/components/shared/ServerErrorAlert";
import { Badge } from "@/components/ui/badge";
import { Card, CardContent, CardFooter, CardHeader, CardTitle } from "@/components/ui/card";
import { Table, TableBody, TableCell, TableFooter, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { cn, formatDate, formatPrice } from "@/lib/utils";

/** Вимога 1: пов'язані таблиці GENRES → FILMS → RENTALS (і редактори жанру EDITORS). */
const CatalogPage = () => {
  const [searchParams, setSearchParams] = useSearchParams();
  const genreParam = Number(searchParams.get("genre")) || null;
  const filmParam = Number(searchParams.get("film")) || null;

  const genresQuery = useQuery({ queryKey: ["genres"], queryFn: getGenres });
  const genreId = genreParam ?? genresQuery.data?.[0]?.id ?? null;
  const genre = genresQuery.data?.find((g) => g.id === genreId);

  const filmsQuery = useQuery({
    queryKey: ["films-by-genre", genreId],
    queryFn: () => getFilmsByGenre(genreId!),
    enabled: genreId !== null,
  });
  const editorsQuery = useQuery({
    queryKey: ["editors-by-genre", genreId],
    queryFn: () => getEditorsByGenre(genreId!),
    enabled: genreId !== null,
  });

  const films = filmsQuery.data ?? [];
  const film = films.find((f) => f.id === filmParam) ?? films[0];

  const rentalsQuery = useQuery({
    queryKey: ["rentals-by-film", film?.id],
    queryFn: () => getRentalsByFilm(film!.id),
    enabled: !!film,
  });
  const rentals = rentalsQuery.data ?? [];

  useEffect(() => {
    document.title = "Каталог — Онлайн-кінотеатр";
  }, []);

  const selectGenre = (id: number) => setSearchParams({ genre: String(id) });
  const selectFilm = (id: number) => setSearchParams({ genre: String(genreId), film: String(id) });

  const error = genresQuery.error ?? filmsQuery.error ?? editorsQuery.error ?? rentalsQuery.error;

  return (
    <>
      <PageHeader
        requirement="Вимога 1 · пов'язані таблиці"
        title="Каталог фільмів"
        description="Перегляд інформації з пов'язаних таблиць: GENRES → FILMS → RENTALS, а також EDITORS жанру. Оберіть жанр, потім фільм."
      />

      {error && (
        <div className="mb-4">
          <ServerErrorAlert error={error} />
        </div>
      )}

      <div className="grid gap-6 lg:grid-cols-[280px_1fr]">
        {/* Головні дані: жанри та редактори */}
        <div className="space-y-6">
          <Card>
            <CardHeader>
              <CardTitle className="text-base">
                <Tags className="h-4 w-4" /> Жанри <span className="font-normal text-muted-foreground">(GENRES)</span>
              </CardTitle>
            </CardHeader>
            {genresQuery.isLoading && <LoadingState />}
            <div className="flex flex-col p-2">
              {genresQuery.data?.map((g) => (
                <button
                  key={g.id}
                  type="button"
                  onClick={() => selectGenre(g.id)}
                  className={cn(
                    "flex items-start justify-between gap-2 rounded-md px-3 py-2 text-left transition-colors hover:bg-muted",
                    g.id === genreId && "bg-primary text-primary-foreground hover:bg-primary",
                  )}
                >
                  <span>
                    <span className="block font-medium">{g.name}</span>
                    <span className={cn("block text-xs", g.id === genreId ? "opacity-80" : "text-muted-foreground")}>
                      {g.info ?? "—"}
                    </span>
                  </span>
                  <Badge variant={g.id === genreId ? "secondary" : "outline"}>{g.filmsCount}</Badge>
                </button>
              ))}
            </div>
          </Card>

          <Card>
            <CardHeader>
              <CardTitle className="text-base">
                <UserRound className="h-4 w-4" /> Редактори <span className="font-normal text-muted-foreground">(EDITORS)</span>
              </CardTitle>
            </CardHeader>
            <CardContent className="space-y-3 py-4">
              {editorsQuery.data?.length === 0 && <p className="text-sm text-muted-foreground">Редакторів не призначено</p>}
              {editorsQuery.data?.map((e) => (
                <div key={e.id} className="text-sm">
                  <div className="font-medium">{e.fullName}</div>
                  {e.email && (
                    <div className="flex items-center gap-1 text-xs text-muted-foreground">
                      <Mail className="h-3 w-3" /> {e.email}
                    </div>
                  )}
                  {e.information && <div className="text-xs text-muted-foreground">{e.information}</div>}
                </div>
              ))}
            </CardContent>
            <CardFooter>
            </CardFooter>
          </Card>
        </div>

        {/* Підлеглі дані: фільми жанру та оренди фільму */}
        <div className="min-w-0 space-y-6">
          <Card>
            <CardHeader>
              <CardTitle className="text-base">
                <Video className="h-4 w-4" /> Фільми жанру «{genre?.name}»
                <span className="font-normal text-muted-foreground">(FILMS ⋈ GENRES ⟕ RENTALS)</span>
              </CardTitle>
            </CardHeader>
            {filmsQuery.isLoading && <LoadingState />}
            {!filmsQuery.isLoading && films.length === 0 && (
              <CardContent className="text-sm text-muted-foreground">У цьому жанрі ще немає фільмів.</CardContent>
            )}
            {films.length > 0 && (
              <Table>
                <TableHeader>
                  <TableRow>
                    <TableHead>#</TableHead>
                    <TableHead>Назва</TableHead>
                    <TableHead>Студія</TableHead>
                    <TableHead>Рік</TableHead>
                    <TableHead>Режисер</TableHead>
                    <TableHead className="text-right">IMDb</TableHead>
                    <TableHead className="text-right">Ціна, грн</TableHead>
                    <TableHead className="text-right">Ліцензії</TableHead>
                    <TableHead className="text-right">Оренд</TableHead>
                  </TableRow>
                </TableHeader>
                <TableBody>
                  {films.map((f) => (
                    <TableRow
                      key={f.id}
                      data-state={f.id === film?.id ? "selected" : undefined}
                      className="cursor-pointer"
                      onClick={() => selectFilm(f.id)}
                    >
                      <TableCell className="text-muted-foreground">{f.id}</TableCell>
                      <TableCell className="font-medium text-primary">
                        {f.title}
                        {f.quality && (
                          <Badge variant="outline" className="ml-2 font-normal">
                            {f.quality}
                          </Badge>
                        )}
                      </TableCell>
                      <TableCell>{f.studio}</TableCell>
                      <TableCell>{f.year ?? "—"}</TableCell>
                      <TableCell>{f.director ?? "—"}</TableCell>
                      <TableCell className="text-right">{f.imdb ?? "—"}</TableCell>
                      <TableCell className="text-right">{formatPrice(f.price)}</TableCell>
                      <TableCell className="text-right">
                        {f.licenses === 0 ? <Badge variant="destructive">0</Badge> : f.licenses}
                      </TableCell>
                      <TableCell className="text-right">{f.rentalsCount}</TableCell>
                    </TableRow>
                  ))}
                </TableBody>
              </Table>
            )}
            <CardFooter>
            </CardFooter>
          </Card>

          {film && (
            <Card>
              <CardHeader className="flex-row items-center justify-between space-y-0">
                <CardTitle className="text-base">
                  <Receipt className="h-4 w-4" /> Оренди фільму «{film.title}»
                  <span className="font-normal text-muted-foreground">(RENTALS ⋈ FILMS)</span>
                </CardTitle>
                <Link to={`/rental?film=${film.id}`} className="flex items-center gap-1 text-sm text-primary hover:underline">
                  <PlusCircle className="h-4 w-4" /> Нова оренда
                </Link>
              </CardHeader>
              {rentalsQuery.isLoading && <LoadingState />}
              {!rentalsQuery.isLoading && rentals.length === 0 && (
                <CardContent className="text-sm text-muted-foreground">Цей фільм ще не орендували.</CardContent>
              )}
              {rentals.length > 0 && (
                <Table>
                  <TableHeader>
                    <TableRow>
                      <TableHead>№ оренди</TableHead>
                      <TableHead>№ замовлення</TableHead>
                      <TableHead>Дата</TableHead>
                      <TableHead className="text-right">Кількість</TableHead>
                      <TableHead className="text-right">Ціна</TableHead>
                      <TableHead className="text-right">Сума, грн</TableHead>
                    </TableRow>
                  </TableHeader>
                  <TableBody>
                    {rentals.map((r) => (
                      <TableRow key={r.id}>
                        <TableCell>{r.id}</TableCell>
                        <TableCell>{r.orderNo}</TableCell>
                        <TableCell>{formatDate(r.rentDate)}</TableCell>
                        <TableCell className="text-right">{r.quantity}</TableCell>
                        <TableCell className="text-right">{formatPrice(r.filmPrice)}</TableCell>
                        <TableCell className="text-right font-semibold">{formatPrice(r.total)}</TableCell>
                      </TableRow>
                    ))}
                  </TableBody>
                  <TableFooter>
                    <TableRow>
                      <TableCell colSpan={3}>Разом</TableCell>
                      <TableCell className="text-right">{rentals.reduce((s, r) => s + r.quantity, 0)}</TableCell>
                      <TableCell />
                      <TableCell className="text-right">{formatPrice(rentals.reduce((s, r) => s + r.total, 0))}</TableCell>
                    </TableRow>
                  </TableFooter>
                </Table>
              )}
              <CardFooter>
              </CardFooter>
            </Card>
          )}
        </div>
      </div>
    </>
  );
};

export default CatalogPage;
