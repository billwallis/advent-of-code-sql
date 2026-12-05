with recursive

input(content) as (
    select content.rtrim(e'\n')
    from read_text('{{ file }}')
),

buttons as (
    select
        unnest(split(content, ' ')) as button,
        case
            when button like '[_]'    then 'append'
            when button like '[*_]'   then 'multiply'
            when button like '[/_]'   then 'divide'
            when button like '[_->_]' then 'replace'
            when button = '[oct]'     then 'oct'
            when button = '[bksp]'    then 'bksp'
        end as op,
        case
            when button like '[_]'    then {append: button[2]::int}
            when button like '[*_]'   then {multiply: button[3]::int}
            when button like '[/_]'   then {divide: button[3]::int}
            when button like '[_->_]' then {source: button[2], target: button[5]}
            when button = '[oct]'     then null
            when button = '[bksp]'    then null
        end as val,
    from input
),

presses(value, i, seen) as (
        select '0', 0, ['0']
    union all (
        with press as (
            select
                presses.i + 1 as i,
                presses.seen,
                presses.value as old_value,
                case buttons.op
                    when 'append'
                        then if(
                            presses.value = '0',
                            buttons.val.append::text,
                            presses.value || buttons.val.append
                        )
                    when 'multiply'
                        then (presses.value::int * buttons.val.multiply)::text
                    when 'divide'
                        then (floor(presses.value::int / buttons.val.divide)::int)::text
                    when 'replace'
                        then replace(presses.value, buttons.val.source, buttons.val.target)
                    when 'oct'
                        then format('{:o}', presses.value::int)
                    when 'bksp'
                        then if(
                            len(presses.value) = 1,
                            '0',
                            left(presses.value, -1 + len(presses.value))
                        )
                end as new_value,
            if(len(new_value) > 4, old_value, new_value) as _value,
            from presses
                cross join buttons
        )

        select distinct
            _value,
            i,
            list_sort(list_distinct(list_concat(seen, list(_value) over ()))),
        from press
        where not list_contains(seen, _value)
    )
)

select sum(distinct value::int)
from presses
