with

input(content) as (
    select content.rtrim(e'\n')
    from read_text('{{ file }}')
)

from input
;
