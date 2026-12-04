create macro dist(x_1, y_1, x_2, y_2) as
    sqrt(power(x_1 - x_2, 2) + power(y_1 - y_2, 2))
;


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

candidates as (
    select
        {rid: tl.row_id, cid: tl.col_id} as tl_node,
        {rid: bl.row_id, cid: bl.col_id} as bl_node,
        {rid: tr.row_id, cid: tr.col_id} as tr_node,
        {rid: br.row_id, cid: br.col_id} as br_node,
        list_sort([tl_node, bl_node, tr_node, br_node]) as nodes,
    from forest as tl
        inner join forest as bl
            on (tl.row_id, tl.col_id) != (bl.row_id, bl.col_id)
        inner join forest as br
            on (tl.row_id, tl.col_id) != (br.row_id, br.col_id)
            and (bl.row_id, bl.col_id) != (br.row_id, br.col_id)
            /* tl<->bl == bl<->br */
            and (
                dist(tl.row_id, tl.col_id, bl.row_id, bl.col_id)
                = dist(bl.row_id, bl.col_id, br.row_id, br.col_id)
            )
        inner join forest as tr
            on (tl.row_id, tl.col_id) != (tr.row_id, tr.col_id)
            and (bl.row_id, bl.col_id) != (tr.row_id, tr.col_id)
            and (br.row_id, br.col_id) != (tr.row_id, tr.col_id)
            /* tl<->bl == tl<->tr */
            and (
                dist(tl.row_id, tl.col_id, bl.row_id, bl.col_id)
                = dist(tl.row_id, tl.col_id, tr.row_id, tr.col_id)
            )
            /* tl<->bl == tr<->br */
            and (
                dist(tl.row_id, tl.col_id, bl.row_id, bl.col_id)
                = dist(tr.row_id, tr.col_id, br.row_id, br.col_id)
            )
            /* tl<->bl == tr<->br */
            and (
                dist(tl.row_id, tl.col_id, br.row_id, br.col_id)
                = dist(bl.row_id, bl.col_id, tr.row_id, tr.col_id)
            )
)

select count(distinct nodes)
from candidates
