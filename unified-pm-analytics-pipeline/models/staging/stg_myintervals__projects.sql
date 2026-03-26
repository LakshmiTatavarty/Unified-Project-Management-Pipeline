with source as (

    select * from {{ source('myintervals', 'project') }}

),

renamed as (

    select
        -- keys
        id                              as project_id,
        clientid                        as client_id,

        -- attributes
        title                           as project_name,
        description,
        status                          as project_status,

        -- budget
        cast(budget as float)           as budget_hours,

        -- dates
        cast(datecreated as timestamp)  as created_at,
        cast(dateupdated as timestamp)  as updated_at,

        -- meta
        _fivetran_synced                as synced_at

    from source

)

select * from renamed
