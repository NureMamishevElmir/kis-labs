import { useEffect, useState, type FormEvent } from "react";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { CheckCircle2, ListOrdered, Loader2, Play, Tag, Zap } from "lucide-react";

import { getFilms } from "@/api/catalog";
import { changePrice } from "@/api/price";
import { ApiError } from "@/api/http";
import PageHeader from "@/components/shared/PageHeader";
import ServerErrorAlert from "@/components/shared/ServerErrorAlert";
import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardFooter, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Select } from "@/components/ui/select";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { cn, formatPrice } from "@/lib/utils";

const MISSING_FILM_ID = 999;

const SCENARIOS = [
  { filmId: 1, delta: 100, expect: "E2021 Негативна ціна" },
  { filmId: 1, delta: 50, expect: "E2022 Зниження > 50%" },
  { filmId: 1, delta: -10, expect: "E2023 Подорожчання" },
  { filmId: 9, delta: 5, expect: "E2024 Знижка не потрібна" },
  { filmId: 7, delta: 40, expect: "E2025 Збільшити знижку" },
  { filmId: MISSING_FILM_ID, delta: 5, expect: "E2020 Фільм не знайдено" },
];

const EXCEPTIONS = [
  { code: 2020, name: "e_no_film", condition: "фільму немає (NO_DATA_FOUND)", message: "Фільм N не знайдено" },
  { code: 2021, name: "e_negative", condition: "нова ціна < 0", message: "Негативна ціна" },
  { code: 2022, name: "e_big_cut", condition: "нова ціна < ціна / 2", message: "Зниження ціни більше, ніж на 50%" },
  { code: 2023, name: "e_rise", condition: "нова ціна > ціна", message: "Подорожчання" },
  { code: 2024, name: "e_no_need", condition: "ліцензій < c_min_licenses (10)", message: "Знижка не потрібна" },
  { code: 2025, name: "e_more_cut", condition: "ліцензій > 100 і зниження 30–50%", message: "Збільшити знижку на 10%" },
];

/** Вимога 4: користувацькі виключення процедури cinema_pkg.change_price перехоплюються й показуються клієнту. */
const PricePage = () => {
  const queryClient = useQueryClient();
  const [filmId, setFilmId] = useState("");
  const [delta, setDelta] = useState("");

  const filmsQuery = useQuery({ queryKey: ["films"], queryFn: getFilms });
  const selected = filmsQuery.data?.find((f) => f.id === Number(filmId));

  useEffect(() => {
    document.title = "Зміна ціни — Онлайн-кінотеатр";
  }, []);

  const mutation = useMutation({
    mutationFn: changePrice,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ["films"] });
      queryClient.invalidateQueries({ queryKey: ["films-by-genre"] });
    },
  });

  const onSubmit = (event: FormEvent) => {
    event.preventDefault();
    mutation.mutate({ filmId: Number(filmId), delta: Number(delta) });
  };

  const applyScenario = (scenario: (typeof SCENARIOS)[number]) => {
    setFilmId(String(scenario.filmId));
    setDelta(String(scenario.delta));
    mutation.reset();
  };

  const errorCode = mutation.error instanceof ApiError ? mutation.error.details.code : null;
  const result = mutation.data;

  return (
    <>
      <PageHeader
        requirement="Вимога 4 · виключення сервера"
        title="Зміна ціни фільму"
        description="Процедура на сервері перевіряє бізнес-правила і викликає RAISE EXCEPTION … USING ERRCODE; backend перехоплює PostgresException (SQLSTATE E20xx) і повертає HTTP 400 з кодом і текстом, клієнт показує їх."
      />

      <div className="grid gap-6 lg:grid-cols-[420px_1fr]">
        <div className="space-y-6">
          <Card>
            <CardHeader>
              <CardTitle className="text-base">
                <Tag className="h-4 w-4" /> Знизити ціну
              </CardTitle>
            </CardHeader>
            <CardContent>
              <form className="space-y-4" onSubmit={onSubmit}>
                <div>
                  <Label htmlFor="film">
                    Фільм
                  </Label>
                  <Select id="film" required value={filmId} onChange={(e) => setFilmId(e.target.value)}>
                    <option value="">— оберіть фільм —</option>
                    {filmsQuery.data?.map((f) => (
                      <option key={f.id} value={f.id}>
                        {f.id}. {f.title} — {formatPrice(f.price)} грн, ліцензій: {f.licenses}
                      </option>
                    ))}
                    <option value={MISSING_FILM_ID}>{MISSING_FILM_ID}. Неіснуючий фільм</option>
                  </Select>
                </div>
                <div>
                  <Label htmlFor="delta">
                    На скільки знизити, грн
                  </Label>
                  <Input id="delta" type="number" step="0.01" required value={delta} onChange={(e) => setDelta(e.target.value)} />
                </div>
                <Button type="submit" className="w-full" disabled={mutation.isPending}>
                  {mutation.isPending ? <Loader2 className="animate-spin" /> : <Play />}
                  Виконати CHANGE_PRICE
                </Button>
              </form>
            </CardContent>
            <CardFooter>
            </CardFooter>
          </Card>

          <Card>
            <CardHeader>
              <CardTitle className="text-base">
                <Zap className="h-4 w-4" /> Сценарії для перевірки
              </CardTitle>
            </CardHeader>
            <div className="flex flex-col p-2">
              {SCENARIOS.map((s) => (
                <button
                  key={`${s.filmId}-${s.delta}`}
                  type="button"
                  onClick={() => applyScenario(s)}
                  className="flex justify-between gap-3 rounded-md px-3 py-2 text-left text-sm hover:bg-muted"
                >
                  <span className="font-mono">
                    change_price({s.filmId}, {s.delta})
                  </span>
                  <span className="text-muted-foreground">{s.expect}</span>
                </button>
              ))}
            </div>
          </Card>
        </div>

        <div className="space-y-4">
          {mutation.isError && <ServerErrorAlert error={mutation.error} />}

          {result && (
            <Alert variant="success" data-testid="price-success">
              <CheckCircle2 />
              <AlertTitle className="text-base">Ціну змінено</AlertTitle>
              <AlertDescription className="text-foreground">
                <p>
                  «{result.filmTitle}»: <strong>{formatPrice(result.oldPrice)}</strong> → <strong>{formatPrice(result.newPrice)}</strong> грн
                </p>
                {result.rolledBack && <p className="text-xs">Демо-режим: зміни відкочено (ROLLBACK).</p>}
              </AlertDescription>
            </Alert>
          )}

          {!result && !mutation.isError && selected && (
            <Alert>
              <Tag />
              <AlertDescription>
                Обрано «{selected.title}»: ціна <strong>{formatPrice(selected.price)}</strong> грн, ліцензій{" "}
                <strong>{selected.licenses}</strong>.
              </AlertDescription>
            </Alert>
          )}

          <Card>
            <CardHeader>
              <CardTitle className="text-base">
                <ListOrdered className="h-4 w-4" /> Виключення процедури CHANGE_PRICE
              </CardTitle>
            </CardHeader>
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Код</TableHead>
                  <TableHead>Виключення</TableHead>
                  <TableHead>Умова</TableHead>
                  <TableHead>Повідомлення сервера</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {EXCEPTIONS.map((e) => (
                  <TableRow key={e.code} className={cn(errorCode === e.code && "bg-destructive/10 hover:bg-destructive/10")}>
                    <TableCell className="font-mono">E{e.code}</TableCell>
                    <TableCell>
                      <code>{e.name}</code>
                    </TableCell>
                    <TableCell>{e.condition}</TableCell>
                    <TableCell>{e.message}</TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          </Card>
        </div>
      </div>
    </>
  );
};

export default PricePage;
