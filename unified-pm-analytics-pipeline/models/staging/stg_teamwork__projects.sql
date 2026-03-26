with source as (

    select * from {{ source('teamwork', 'project') }}
    where _fivetran_deleted = false

),

renamed as (

    select
        -- keys
        id                              as project_id,
        company_id,

        -- attributes
        name                            as project_name,
        description,
        status                          as project_status,
        category_id,

        -- people
        created_by_user_id,

        -- dates
        cast(created_on as timestamp)   as created_at,
        cast(last_changed_on as timestamp) as updated_at,
        cast(start_date as date)        as start_date,
        cast(end_date as date)          as end_date,

        -- meta
        _fivetran_synced                as synced_at

    from source

)

select * from renamed
