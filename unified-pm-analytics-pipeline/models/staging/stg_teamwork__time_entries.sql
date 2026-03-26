with source as (

    select * from {{ source('teamwork', 'time_entry') }}
    where _fivetran_deleted = false

),

renamed as (

    select
        -- keys
        id                              as time_entry_id,
        project_id,
        task_id,
        person_id                       as user_id,

        -- attributes
        description,
        isbillable                      as is_billable,

        -- time — normalise to decimal hours
        hours + round(minutes / 60.0, 4) as hours_logged,
        hours                           as hours_raw,
        minutes                         as minutes_raw,

        -- dates
        cast(date as date)              as logged_date,
        cast(created_at as timestamp)   as created_at,
        cast(updated_at as timestamp)   as updated_at,

        -- meta
        _fivetran_synced                as synced_at

    from source

)

select * from renamed
