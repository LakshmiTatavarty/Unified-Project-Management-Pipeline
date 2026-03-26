with source as (

    select * from {{ source('teamwork', 'task') }}
    where _fivetran_deleted = false

),

renamed as (

    select
        -- keys
        id                              as task_id,
        project_id,
        task_list_id,
        parent_task_id,
        assignee_id                     as assigned_user_id,

        -- attributes
        content                         as task_name,
        description,
        status                          as task_status,
        priority,

        -- booleans
        completed                       as is_completed,
        has_reminders                   as has_reminders,

        -- dates
        cast(due_date as date)          as due_date,
        cast(start_date as date)        as start_date,
        cast(completed_on as timestamp) as completed_at,
        cast(created_on as timestamp)   as created_at,
        cast(last_changed_on as timestamp) as updated_at,

        -- estimates
        estimated_minutes,

        -- meta
        _fivetran_synced                as synced_at

    from source

)

select * from renamed
