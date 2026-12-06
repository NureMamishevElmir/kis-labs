import { useEffect, useState, type FormEvent } from "react";
import { useQuery } from "@tanstack/react-query";
import { Building2, Hash, TrendingDown } from "lucide-react";

import { countFilms, getGenreStudios, getLessThanAvg } from "@/api/analytics";
import { getGenres } from "@/api/catalog";
import LoadingState from "@/components/shared/LoadingState";
import PageHeader from "@/components/shared/PageHeader";
import ServerErrorAlert from "@/components/shared/ServerErrorAlert";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardFooter, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Select } from "@/components/ui/select";
import { formatPrice } from "@/lib/utils";

const ResultLabel = ({ type }: { type: string }) => (
  <div className="text-xs text-muted-foreground">Результат ({type}):</div>
);

/** Lab point 3: functions of the cinema_pkg schema executed on the server, results shown in the app. */
const AnalyticsPage = () => {
  const genresQuery = useQuery({ queryKey: ["genres"], queryFn: getGenres });

  const [genre, setGenre] = useState("");
  const [priceInput, setPriceInput] = useState("50");
  const [price, setPrice] = useState(50);

  useEffect(() => {
    document.title = "Аналітика — Онлайн-кінотеатр";
  }, []);

  useEffect(() => {
    if (!genre && genresQuery.data?.length) setGenre(genresQuery.data[0].name);
  }, [genresQuery.data, genre]);

  const studiosQuery = useQuery({
    queryKey: ["genre-studios", genre],
    queryFn: () => getGenreStudios(genre),
    enabled: !!genre,
  });
  const lessThanAvgQuery = useQuery({ queryKey: ["less-than-avg"], queryFn: getLessThanAvg });
  const countQuery = useQuery({ queryKey: ["count-films", price], queryFn: () => countFilms(price) });

  const onCountSubmit = (event: FormEvent) => {
    event.preventDefault();
    setPrice(Number(priceInput));
  };

  const error = genresQuery.error ?? studiosQuery.error ?? lessThanAvgQuery.error ?? countQuery.error;

  return (
    <>
      <PageHeader
        requirement="Вимога 3 · функції"
        title="Аналітика"
        description="Виконання функцій схеми cinema_pkg на сервері та показ їх результату в застосунку."
      />

      {error && (
        <div className="mb-4">
          <ServerErrorAlert error={error} />
        </div>
      )}

      <div className="grid gap-6 lg:grid-cols-3">
        {/* GENRE_STUDIOS */}
        <Card className="flex flex-col">
          <CardHeader>
            <CardTitle className="text-base">
              <Building2 className="h-4 w-4" /> Студії жанру
            </CardTitle>
          </CardHeader>
          <CardContent className="flex-1 space-y-4">
            <div>
              <Label htmlFor="genre">
                Жанр
              </Label>
              <Select id="genre" value={genre} onChange={(e) => setGenre(e.target.value)}>
                {genresQuery.data?.map((g) => (
                  <option key={g.id} value={g.name}>
                    {g.name}
                  </option>
                ))}
              </Select>
            </div>
            <div>
              <ResultLabel type="VARCHAR" />
              {studiosQuery.isLoading && <LoadingState />}
              {studiosQuery.data && studiosQuery.data.studioList.length === 0 && (
                <p className="py-2 italic text-muted-foreground">NULL — у жанрі «{studiosQuery.data.genre}» немає фільмів</p>
              )}
              {studiosQuery.data && studiosQuery.data.studioList.length > 0 && (
                <>
                  <div className="flex flex-wrap gap-2 py-2">
                    {studiosQuery.data.studioList.map((s) => (
                      <Badge key={s} className="text-sm font-normal">
                        {s}
                      </Badge>
                    ))}
                  </div>
                  <div className="font-mono text-xs text-muted-foreground">'{studiosQuery.data.studios}'</div>
                </>
              )}
            </div>
          </CardContent>
          <CardFooter>
          </CardFooter>
        </Card>

        {/* LESS_THAN_AVG */}
        <Card className="flex flex-col">
          <CardHeader>
            <CardTitle className="text-base">
              <TrendingDown className="h-4 w-4" /> Дешевші за середню ціну
            </CardTitle>
          </CardHeader>
          <CardContent className="flex-1">
            <ResultLabel type="INTEGER" />
            {lessThanAvgQuery.isLoading && <LoadingState />}
            {lessThanAvgQuery.data && (
              <>
                <div className="text-5xl font-bold text-primary" data-testid="less-than-avg">
                  {lessThanAvgQuery.data.count}
                </div>
                <p className="mt-2 text-sm text-muted-foreground">
                  фільмів мають ціну, меншу за середню (<strong>{formatPrice(lessThanAvgQuery.data.averagePrice)}</strong> грн).
                  Функція без параметрів — обчислюється при кожному відкритті сторінки.
                </p>
              </>
            )}
          </CardContent>
          <CardFooter>
          </CardFooter>
        </Card>

        {/* COUNT_FILMS */}
        <Card className="flex flex-col">
          <CardHeader>
            <CardTitle className="text-base">
              <Hash className="h-4 w-4" /> Кількість дешевших за ціну
            </CardTitle>
          </CardHeader>
          <CardContent className="flex-1 space-y-4">
            <form onSubmit={onCountSubmit}>
              <Label htmlFor="price">
                Ціна, грн
              </Label>
              <div className="flex gap-2">
                <Input id="price" type="number" step="0.01" min={0} value={priceInput} onChange={(e) => setPriceInput(e.target.value)} />
                <Button type="submit">Виконати</Button>
              </div>
            </form>
            <div>
              <ResultLabel type="INTEGER" />
              {countQuery.isLoading && <LoadingState />}
              {countQuery.data && (
                <>
                  <div className="text-5xl font-bold text-primary" data-testid="count-films">
                    {countQuery.data.count}
                  </div>
                  <details className="mt-2 text-sm">
                    <summary className="cursor-pointer text-muted-foreground">
                      Перевірка звичайним SELECT ({countQuery.data.films.length})
                    </summary>
                    <ul className="mt-1 list-disc pl-5">
                      {countQuery.data.films.map((f) => (
                        <li key={f.id}>
                          {f.title} — {formatPrice(f.price)}
                        </li>
                      ))}
                    </ul>
                  </details>
                </>
              )}
            </div>
          </CardContent>
          <CardFooter>
          </CardFooter>
        </Card>
      </div>
    </>
  );
};

export default AnalyticsPage;
