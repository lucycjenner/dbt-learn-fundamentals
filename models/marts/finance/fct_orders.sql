{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='order_id',
        on_schema_change='fail'
    )
}}

with orders as (
    select * from {{ ref('stg_jaffle_shop__orders') }}
),
payments as (
    select * from {{ ref('stg_stripe__payments') }}
),
order_payments as (
    select
        order_id,
        sum (case when payment_status = 'success' then payment_amount end) as amount
    from payments
    group by order_id
),
final as (
    select
        o.order_id,
        o.customer_id,
        o.order_date,
        coalesce(p.amount,0) as amount
    from orders as o
        left join order_payments as p
            on o.order_id = p.order_id
)
select *
from final
{% if is_incremental() %}
    -- this filter will only be applied on an incremental run
    where order_date > (select max(order_date) from {{ this }}) 
{% endif %}

