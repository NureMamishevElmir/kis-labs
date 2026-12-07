namespace DomainEntity.Exceptions;

/// <summary>
/// Коди SQLSTATE користувацьких виключень, які збуджує база даних cinema
/// (RAISE EXCEPTION … USING ERRCODE у схемі cinema_pkg і тригерах ЛР3). Усі вони належать до класу "E2".
/// </summary>
public static class DbErrorCodes
{
    public const string UserDefinedClass = "E2";

    public const string NoFilm = "E2020";
    public const string Negative = "E2021";
    public const string BigCut = "E2022";
    public const string Rise = "E2023";
    public const string NoNeed = "E2024";
    public const string MoreCut = "E2025";
    public const string NoLicenses = "E2030";
    public const string BadPercent = "E2031";
    public const string KeepLastFilm = "E2041";
    public const string LastFilmDelete = "E2042";
    public const string LastFilmMove = "E2043";

    public static bool IsUserDefined(string? sqlState) =>
        sqlState is { Length: 5 } && sqlState.StartsWith(UserDefinedClass, StringComparison.Ordinal);

    /// <summary>"E2021" → 2021 (numeric code for ResponseBase.ErrorCode).</summary>
    public static int ToNumber(string sqlState) => int.TryParse(sqlState[1..], out var number) ? number : 0;

    /// <summary>SQLSTATE → (DB exception name, Ukrainian title, hint).</summary>
    public static readonly IReadOnlyDictionary<string, (string Name, string Title, string Hint)> Descriptions =
        new Dictionary<string, (string, string, string)>
        {
            [NoFilm] = ("cinema_pkg.e_no_film", "Фільм не знайдено",
                "Фільму з таким кодом немає в таблиці FILMS. Оберіть інший фільм."),
            [Negative] = ("cinema_pkg.e_negative", "Негативна ціна",
                "Зниження більше за поточну ціну — нова ціна стала б від'ємною."),
            [BigCut] = ("cinema_pkg.e_big_cut", "Занадто велике зниження ціни",
                "Нова ціна не може бути меншою за половину поточної (зниження > 50%)."),
            [Rise] = ("cinema_pkg.e_rise", "Подорожчання заборонене",
                "Процедура лише знижує ціну: величина зниження має бути додатною."),
            [NoNeed] = ("cinema_pkg.e_no_need", "Знижка не потрібна",
                "У фільму менше ліцензій, ніж c_min_licenses = 10 — знижувати ціну немає сенсу."),
            [MoreCut] = ("cinema_pkg.e_more_cut", "Потрібна більша знижка",
                "Фільм має понад 100 ліцензій, а зниження в межах 30–50% — збільште знижку на 10%."),
            [NoLicenses] = ("cinema_pkg.e_no_licenses", "Не вистачає ліцензій",
                "Кількість в оренді перевищує доступну кількість ліцензій фільму. Зменште кількість."),
            [BadPercent] = ("cinema_pkg.e_bad_percent", "Некоректний відсоток знижки",
                "Відсоток знижки має бути від 1 до 99."),
            [KeepLastFilm] = ("тригер KEEP_LAST_FILM", "У жанрі не залишиться фільмів з ліцензіями",
                "Операція залишила б жанр без жодного фільму з доступними ліцензіями."),
            [LastFilmDelete] = ("тригер KEEP_LAST_FILM", "Не можна видалити останній фільм жанру",
                "У жанрі має залишитися хоча б один фільм."),
            [LastFilmMove] = ("тригер KEEP_LAST_FILM", "Не можна перенести останній фільм жанру",
                "У жанрі має залишитися хоча б один фільм."),
        };
}
