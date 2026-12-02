with

input(content) as (
    select content.rtrim(e'\n')
    from read_text('{{ file }}')
),

waypoints as (
    select
        ['r', 'o', 'y', 'g', 'b', 'v'] as waypoints,
        -1 + generate_subscripts(waypoints) as waypoint_id,
        unnest(waypoints) as waypoint,
),

distances as (
    select
        f.waypoint as from_waypoint,
        t.waypoint as to_waypoint,
        (
            t.waypoint_id
            - f.waypoint_id
            + if(f.waypoint_id >= t.waypoint_id, 6, 0)
        ) as distance
    from waypoints as f
        cross join waypoints as t
),

program as (
    from (
        from input
        select
            split('r' || content, '') as _chars,
            generate_subscripts(_chars) as step,
            unnest(_chars) as waypoint
    )
    select
        step,
        waypoint as from_waypoint,
        lead(waypoint) over (order by step) as to_waypoint,
),

step_distances as (
    select
        program.step,
        from_waypoint,
        to_waypoint,
        distances.distance,
    from program
        left join distances
            using (from_waypoint, to_waypoint)
)

select sum(distance)
from step_distances
