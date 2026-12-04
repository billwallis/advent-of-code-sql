with

input(content) as (
    select content.rtrim(e'\n')
    from read_text('{{ file }}')
),

forest as (
    from (
        from (
            from input
            select
                split(content, e'\n') as _rows,
                generate_subscripts(_rows) as row_id,
                unnest(_rows) as rows,
        )
        select
            split(rows, '') as _col,
            row_id,
            generate_subscripts(_col) as col_id,
            unnest(_col) as col,
    )
    select row_id, col_id
    where col = '#'
),

lens(len) as (
    from generate_series(
        1,
        -1 + (select greatest(max(row_id), max(col_id)) from forest)
    )
)

/*
    tl = top left
    bl = bottom left
    tr = top right
    br = bottom right
*/
select count(*)
from forest as tl
    cross join lens
    inner join forest as bl
        on (tl.row_id + len, tl.col_id) = (bl.row_id, bl.col_id)
    inner join forest as tr
        on (tl.row_id, tl.col_id + len) = (tr.row_id, tr.col_id)
    inner join forest as br
        on (tl.row_id + len, tl.col_id + len) = (br.row_id, br.col_id)
order by all
