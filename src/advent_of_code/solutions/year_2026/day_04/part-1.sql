with recursive

input(content) as (
    select content.rtrim(e'\n')
    from read_text('{{ file }}')
),

barcodes as (
    from (
        from input
        select
            split(content, e'\n') as _barcode,
            generate_subscripts(_barcode) as barcode_id,
            unnest(_barcode) as barcode,
    )
    select
        barcode_id,
        barcode,
        replace(barcode, '?', '_') as pattern
),

colours(colour) as (
    select unnest(['r', 'o', 'y', 'g', 'b', 'v'])
),

pattern_parts(pattern, i) as (
        select colour, 1
        from colours
    union all
        select
            pattern_parts.pattern || colours.colour,
            pattern_parts.i + 1,
        from pattern_parts
            cross join colours
        where pattern_parts.i < (select max(len(barcode)) from barcodes)
),

pattern_candidates(pattern_id, part, pattern) as (
        select row_number() over (), pattern, pattern
        from pattern_parts
    union all
        select
            pattern_id,
            part,
            pattern || part,
        from pattern_candidates
        where len(pattern) < (select max(len(barcode)) from barcodes)
),

patterns as (
    select
        pattern_id,
        part,
        pattern,
        len(part) as cost,
    from pattern_candidates
    qualify 1 = rank() over (
        partition by pattern
        order by cost
    )
)

from (
    from patterns
        cross join barcodes
    where left(patterns.pattern, len(barcodes.pattern)) like barcodes.pattern
    qualify 1 = row_number() over (
        partition by barcodes.barcode_id
        order by patterns.cost
    )
)
select sum(cost)
