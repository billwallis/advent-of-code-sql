with recursive

input(content) as (
    select content.rtrim(e'\n')
    from read_text('{{ file }}')
),

edges as (
    from (
        from input
        select
            unnest(split(content, e'\n')) as _edge,
    )
    select
        split_part(_edge, '-', 1)::int as from_node,
        unnest(split(split_part(_edge, '-', 2), ','))::int as to_node,
),
nodes as (
    from (
            select from_node as node
            from edges
        union all
            select to_node
            from edges
    )
    select node, count(*) as n_edges
    group by node
),

/* Iteratively drop the nodes with the fewest edges */
iter(i, node, n_edges) as (
        select 0, node, n_edges
        from nodes
    union all (
        with reduced_nodes as (
            from iter
            where n_edges > (select min(n_edges) from iter)
        )

        select
            i + 1,
            node,
            (
                select count(*)
                from edges
                where 1=1
                    and edges.from_node in (select node from reduced_nodes)
                    and edges.to_node   in (select node from reduced_nodes)
                    and (0=1
                        or reduced_nodes.node = edges.from_node
                        or reduced_nodes.node = edges.to_node
                    )
            ),
        from reduced_nodes
    )
)

select max_by(node, i)
from iter
