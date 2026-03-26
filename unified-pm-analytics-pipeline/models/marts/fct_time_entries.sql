/*
  fct_time_entries
  ─────────────────────────────────────────────────────────────
  Unified time log fact table combining Teamwork and MyIntervals.
  Grain: one row per time entry per source system.

  Consumers can filter by source_system to see per-tool data,
  or aggregate across both for total hours.
*/

with teamwork_time as (

    select
        'teamwork'                      as source_system,
        cast(time_entry_id as varchar)  as source_time_entry_id,
        cast(project_id as varchar)     as source_project_id,
        cast(task_id as varchar)        as source_task_id,
        cast(user_id as varchar)        as source_user_id,
        description,
        is_billable,
        hours_logged,
        logged_date,
        created_at,
        updated_at
    from {{ ref('stg_teamwork__time_entries') }}

),

myintervals_time as (

    select
        'myintervals'                   as source_system,
        cast(time_entry_id as varchar)  as source_time_entry_id,
        cast(project_id as varchar)     as source_project_id,
        cast(task_id as varchar)        as source_task_id,
        cast(user_id as varchar)        as source_user_id,
        description,
        is_billable,
        hours_logged,
        logged_date,
        null                            as created_at,
        updated_at
    from {{ ref('stg_myintervals__time_entries') }}

),

unioned as (

    select * from teamwork_time
    union all
    select * from myintervals_time

),

final as (

    select
        {{ dbt_utils.generate_surrogate_key(['source_system', 'source_time_entry_id']) }}
                                        as time_entry_key,
        source_system,
        source_time_entry_id,
        source_project_id,
        source_task_id,
        source_user_id,
        description,
        is_billable,
        hours_logged,

        -- derived
        case when is_billable then hours_logged else 0 end  as billable_hours,
        case when not is_billable then hours_logged else 0 end as non_billable_hours,

        -- dates
        logged_date,
        date_trunc('week',  logged_date)  as logged_week,
        date_trunc('month', logged_date)  as logged_month,
        date_part('year',   logged_date)  as logged_year,

        created_at,
        updated_at

    from unioned

)

select * from final
