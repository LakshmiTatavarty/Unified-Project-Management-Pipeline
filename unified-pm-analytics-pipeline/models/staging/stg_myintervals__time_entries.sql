with source as (

    select * from {{ source('myintervals', 'time') }}

),

renamed as (

    select
        -- keys
        id                              as time_entry_id,
        projectid                       as project_id,
        taskid                          as task_id,
        personid                        as user_id,

        -- attributes
        description,
        billable                        as is_billable,

        -- time — MyIntervals stores as decimal hours string e.g. "1.50"
        cast(time as float)             as hours_logged,

        -- dates
        cast(dateinterval as date)      as logged_date,
        cast(updatedon as timestamp)    as updated_at,

        -- meta
        _fivetran_synced                as synced_at

    from source

)

select * from renamed
