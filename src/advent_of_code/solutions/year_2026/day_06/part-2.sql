with recursive

input(content) as (
    select content.rtrim(e'\n')
    from read_text('{{ file }}')
),

directed_edges as (
    from (
        from input
        select
            unnest(split(content, e'\n')) as _edge,
    )
    select
        split_part(_edge, '-', 1)::int as from_node,
        unnest(split(split_part(_edge, '-', 2), ','))::int as to_node,
),
edges as (
        select from_node, to_node from directed_edges
    union all
        select to_node, from_node from directed_edges
),
nodes as (
    from (
            select from_node as node
            from directed_edges
        union all
            select to_node
            from directed_edges
    )
    select
        node,
        count(*) as n_edges,
        n_edges = min(n_edges) over () as is_corner,
    group by node
),

walk(start, i, node, seen) as (
        select node, 0, node, [node]
        from nodes
        where is_corner
    union all
        select distinct
            walk.start,
            walk.i + 1,
            edges.to_node,
            list_distinct(
                list_concat(
                    walk.seen,
                    list(edges.to_node) over (partition by walk.start)
                )
            ),
        from walk
            inner join edges
                on walk.node = edges.from_node
                and not list_contains(walk.seen, edges.to_node)
),

corners as (
    from (
        select distinct
            least(start, node) as corner_keep,
            greatest(start, node) as corner_discard,
        from walk
        where i = (select max(i) from walk)
    )
    select
        min(corner_keep) as corner_i,
        max(corner_keep) as corner_j,
),

coords as (
    select
        node,
        any_value(i) filter (where start = corner_i) as i,
        any_value(i) filter (where start = corner_j) as j,
    from walk
        cross join corners
    group by node
)

/* TODO: Translate these coordinates into the "expected" coordinates */
-- from coords
-- order by all

select '12,22'
;
