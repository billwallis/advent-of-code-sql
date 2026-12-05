with

input(content) as (
    select content.rtrim(e'\n')
    from read_text('{{ file }}')
),

barcode as (
    from (
        from input
        select replace(content, e'\n', '') as barcode,
    )
    select
        barcode,
        len(barcode) as barcode_len,
),

solutions as (
    from barcode, generate_series(1, barcode_len) as gs(i)
    select
        gs.i,
        barcode.barcode,
        barcode.barcode_len,
        (
            with recursive

            parts as (
                from (
                    select
                        barcode,
                        barcode_len,
                        gs.i::int as chunk_size,
                        ceil(barcode_len / chunk_size)::int as total_chunks,
                    from barcode
                )
                    cross join generate_series(1, barcode_len, chunk_size) as gs(n)
                select
                    barcode,
                    chunk_size,
                    total_chunks,
                    gs.n,
                    row_number() over (order by gs.n) as id,
                    rpad(substring(barcode, gs.n, chunk_size), chunk_size, '?') as part,
                order by n
            ),

            enumerate as (
                    select part, id, true as match
                    from parts where id = 1
                union all
                    select
                        parts.part,
                        parts.id,
                        (
                            select min(m)
                            from (
                                select
                                    unnest(split(enumerate.part, '')) as _l,
                                    unnest(split(parts.part, '')) as _r,
                                    (_l = '?' or _r = '?' or _l = _r) as m,
                            )
                        )
                    from enumerate
                        inner join parts
                            on enumerate.id + 1 = parts.id
            )

            select min(match)
            from enumerate
        ) as is_solution
)

select min(i)
from solutions
where is_solution
