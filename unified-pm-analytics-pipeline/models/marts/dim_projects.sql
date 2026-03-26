/*
  dim_projects
  ─────────────────────────────────────────────────────────────
  Unified project dimension combining Teamwork and MyIntervals.
  Grain: one row per project per source system.
*/

with teamwork_projects as (

    select
        'teamwork'                      as source_system,
        cast(project_id as varchar)     as source_project_id,
        project_name,
        project_status,
        cast(company_id as varchar)     as source_client_id,
        null                            as budget_hours,
        start_date,
        end_date,
        created_at,
        updated_at
    from {{ ref('stg_teamwork__projects') }}

),

myintervals_projects as (

    select
        'myintervals'                   as source_system,
        cast(project_id as varchar)     as source_project_id,
        project_name,
        project_status,
        cast(client_id as varchar)      as source_client_id,
        budget_hours,
        null                            as start_date,
        null                            as end_date,
        created_at,
        updated_at
    from {{ ref('stg_myintervals__projects') }}

),

unioned as (

    select * from teamwork_projects
    union all
    select * from myintervals_projects

),

final as (

    select
        {{ dbt_utils.generate_surrogate_key(['source_system', 'source_project_id']) }}
                                        as project_key,
        source_system,
        source_project_id,
        project_name,
        project_status,
        source_client_id,
        budget_hours,
        start_date,
        end_date,

        -- derived
        case
            when project_status in ('active', 'open')       then 'Active'
            when project_status in ('archived', 'closed')   then 'Closed'
            when project_status = 'on_hold'                 then 'On Hold'
            else 'Unknown'
        end                             as project_status_normalised,

        created_at,
        updated_at

    from unioned

)

select * from final
