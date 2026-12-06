import { useEffect, useState, type FormEvent } from "react";
import { Link, useSearchParams } from "react-router-dom";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { CheckCircle2, Loader2, Play, ShoppingCart, Zap } from "lucide-react";

import { getFilms } from "@/api/catalog";
import { createRental, getNextOrderNo } from "@/api/rental";
import PageHeader from "@/components/shared/PageHeader";
import ServerErrorAlert from "@/components/shared/ServerErrorAlert";
import { Alert, AlertDescription, AlertTitle } from "@/components/ui/alert";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardFooter, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Select } from "@/components/ui/select";

const MISSING_FILM_ID = 999;

const SCENARIOS = [
  { filmId: 1, quantity: 1000, expect: "E2030 Не вистачає ліцензій" },
  { filmId: 9, quantity: 5, expect: "E2030 (у фільму 0 ліцензій)" },
  { filmId: MISSING_FILM_ID, quantity: 1, expect: "E2020 Фільм не знайдено" },
  { filmId: 8, quantity: 70, expect: "E2041 тригер KEEP_LAST_FILM" },
];

/** Lab point 2: stored procedure cinema_pkg.ins_rental called with parameters from the form. */
const RentalPage = () => {
  const queryClient = useQueryClient();
  const [searchParams] = useSearchParams();

  const [orderNo, setOrderNo] = useState("");
  const [filmId, setFilmId] = useState(searchParams.get("film") ?? "");
  const [quantity, setQuantity] = useState("1");
  const [rentDate, setRentDate] = useState("");

  const filmsQuery = useQuery({ queryKey: ["films"], queryFn: getFilms });
  const orderNoQuery = useQuery({ queryKey: ["next-order-no"], queryFn: getNextOrderNo });

  useEffect(() => {
    document.title = "Оренда — Онлайн-кінотеатр";
  }, []);

  useEffect(() => {
    if (orderNoQuery.data && !orderNo) setOrderNo(String(orderNoQuery.data));
  }, [orderNoQuery.data, orderNo]);

  const mutation = useMutation({
    mutationFn: createRental,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ["films"] });
      queryClient.invalidateQueries({ queryKey: ["films-by-genre"] });
      queryClient.invalidateQueries({ queryKey: ["rentals-by-film"] });
      queryClient.invalidateQueries({ queryKey: ["next-order-no"] });
    },
  });

  const onSubmit = (event: FormEvent) => {
    event.preventDefault();
    mutation.mutate({
      orderNo: Number(orderNo),
      filmId: Number(filmId),
      quantity: Number(quantity),
      rentDate: rentDate || null,
    });
  };

  const applyScenario = (scenario: (typeof SCENARIOS)[number]) => {
    setFilmId(String(scenario.filmId));
    setQuantity(String(scenario.quantity));
    mutation.reset();
  };

  const result = mutation.data;

  return (
    <>
      <PageHeader
        requirement="Вимога 2 · збережена процедура"
        title="Оренда фільму"
        description="Виклик збереженої процедури з параметрами, переданими з форми. Процедура перевіряє кількість доступних ліцензій і може згенерувати виключення."
      />

      <div className="grid gap-6 lg:grid-cols-[420px_1fr]">
        <div className="space-y-6">
          <Card>
            <CardHeader>
              <CardTitle className="text-base">
                <ShoppingCart className="h-4 w-4" /> Нова оренда
              </CardTitle>
            </CardHeader>
            <CardContent>
              <form className="space-y-4" onSubmit={onSubmit}>
                <div>
                  <Label htmlFor="orderNo">
                    Номер замовлення
                  </Label>
                  <Input id="orderNo" type="number" min={1} required value={orderNo} onChange={(e) => setOrderNo(e.target.value)} />
                </div>
                <div>
                  <Label htmlFor="film">
                    Фільм
                  </Label>
                  <Select id="film" required value={filmId} onChange={(e) => setFilmId(e.target.value)}>
                    <option value="">— оберіть фільм —</option>
                    {filmsQuery.data?.map((f) => (
                      <option key={f.id} value={f.id}>
                        {f.id}. {f.title} ({f.genreName}) — ліцензій: {f.licenses}
                      </option>
                    ))}
                    <option value={MISSING_FILM_ID}>{MISSING_FILM_ID}. Неіснуючий фільм (E2020)</option>
                  </Select>
                </div>
                <div className="grid grid-cols-2 gap-3">
                  <div>
                    <Label htmlFor="quantity">
                      Кількість
                    </Label>
                    <Input id="quantity" type="number" min={1} required value={quantity} onChange={(e) => setQuantity(e.target.value)} />
                  </div>
                  <div>
                    <Label htmlFor="rentDate">
                      Дата
                    </Label>
                    <Input id="rentDate" type="date" value={rentDate} onChange={(e) => setRentDate(e.target.value)} />
                  </div>
                </div>
                <p className="text-xs text-muted-foreground">Порожня дата — спрацює DEFAULT LOCALTIMESTAMP(0).</p>
                <Button type="submit" className="w-full" disabled={mutation.isPending}>
                  {mutation.isPending ? <Loader2 className="animate-spin" /> : <Play />}
                  Виконати INS_RENTAL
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
                  key={`${s.filmId}-${s.quantity}`}
                  type="button"
                  onClick={() => applyScenario(s)}
                  className="flex justify-between gap-3 rounded-md px-3 py-2 text-left text-sm hover:bg-muted"
                >
                  <span className="font-mono">
                    ins_rental(…, {s.filmId}, {s.quantity})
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
            <Alert variant="success" data-testid="rental-success">
              <CheckCircle2 />
              <AlertTitle className="text-base">Оренду оформлено</AlertTitle>
              <AlertDescription className="space-y-1 text-foreground">
                <p>
                  Замовлення <strong>№{result.orderNo}</strong>: фільм «{result.filmTitle}», кількість <strong>{result.quantity}</strong>.
                </p>
                <p>
                  Ліцензії фільму: <strong>{result.licensesBefore}</strong> → <strong>{result.licensesAfter}</strong>
                </p>
                {result.rolledBack && <p className="text-xs">Демо-режим: зміни відкочено (ROLLBACK).</p>}
                <Link className="text-sm text-primary hover:underline" to={`/?film=${result.filmId}`}>
                  Переглянути у каталозі
                </Link>
              </AlertDescription>
            </Alert>
          )}

          {!result && !mutation.isError && (
            <Card className="bg-muted/40">
              <CardContent className="space-y-2 text-sm">
                <h2 className="font-semibold">Що робить процедура</h2>
                <ol className="list-decimal space-y-1 pl-5">
                  <li>
                    Блокує рядок фільму (<code>SELECT … FOR UPDATE</code>) і читає кількість ліцензій.
                  </li>
                  <li>
                    Якщо ліцензій менше, ніж замовлено — <code>RAISE EXCEPTION 'Не вистачає N ліцензій фільму X' USING ERRCODE = 'E2030'</code>.
                  </li>
                  <li>
                    Інакше зменшує <code>films.licenses</code> і додає рядок у <code>RENTALS</code> (тригери аудиту пишуть у AUDIT_PI).
                  </li>
                  <li>
                    Якщо фільму немає — <code>NO_DATA_FOUND</code> → <code>E2020</code>; якщо жанр лишається без ліцензій — тригер{" "}
                    <code>KEEP_LAST_FILM</code> → <code>E2041</code>.
                  </li>
                </ol>
              </CardContent>
            </Card>
          )}
        </div>
      </div>
    </>
  );
};

export default RentalPage;
