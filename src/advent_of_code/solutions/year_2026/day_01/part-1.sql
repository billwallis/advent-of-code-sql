with

input(content) as (
    select content.rtrim(e'\n')
    from read_text('{{ file }}')
)

from (
    select
        unnest(content.split(e'\n'))::int as id,
        count(*)
    from input
    group by id
    order by count(*) desc
    limit 3
)
select product(id)
;
