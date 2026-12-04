-- Doesn't complete for my input :sob:
with recursive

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
        replace(barcode, '?', '_') as pattern,
        len(barcode) as barcode_len,
),

colours(colour) as (
    select unnest(['r', 'o', 'y', 'g', 'b', 'v'])
),

parts(pattern, i, repeated) as (
        select
            colour,
            1,
            repeat(colour, barcode.barcode_len),
        from colours
            cross join barcode
    union all
        select
            parts.pattern || colours.colour as _pattern,
            parts.i + 1 as _i,
            left(repeat(_pattern, ceil(barcode.barcode_len / _i)::int), barcode.barcode_len) as _repeated,
        from parts
            cross join barcode
            cross join colours
        where 1=1
            and parts.i <= barcode.barcode_len
            and _pattern like left(barcode.pattern, _i)
        qualify 0 = count_if(_repeated ilike barcode.pattern) over ()
)

select 1 + max(i)
from parts
