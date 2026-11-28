select o.order_id
	  ,oi.order_item_id
	  ,o.status 
	  ,o.channel 
	  ,o.ordered_at 
	  ,o.customer_id
	  ,c.country 
	  ,c.loyalty_tier 
	  ,c.signup_date
	  ,oi.product_id
	  ,p.product_name
	  ,c2.category_name
	  ,oi.quantity 
	  ,oi.unit_price 
	  ,oi.discount_amount 
	  ,oi.quantity * oi.unit_price as gross_sales
	  ,oi.quantity * oi.unit_price - oi.discount_amount as item_value
	  ,r.refund_amount 
	  ,p2.amount as captured_amount
	  , case
        when oi.order_item_id is not null
        and p2.payment_id is not null
        then oi.quantity * oi.unit_price - oi.discount_amount
        when oi.order_item_id is null
        and p2.payment_id is not null
        then p2.amount
        else null
        end as confirmed_sales
from orders o
left join order_items oi on o.order_id =oi.order_id 
left join customers c on o.customer_id = c.customer_id 
left join products p on oi.product_id = p.product_id 
left join categories c2 on p.category_id = c2.category_id 
left join "returns" r  on oi.order_item_id = r.order_item_id  
left join payments p2 on o.order_id = p2.order_id and p2.status = 'captured'
order by 1 
