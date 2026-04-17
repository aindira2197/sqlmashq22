CREATE OR REPLACE VIEW Customer_RFM_Analysis AS
WITH LastPurchase AS (
    SELECT 
        cust_id, 
        MAX(order_date) AS most_recent_order,
        COUNT(order_id) AS frequency,
        SUM(total_amount) AS monetary_value
    FROM Orders
    GROUP BY cust_id
),
RFM_Scores AS (
    SELECT 
        lp.cust_id,
        DATEDIFF(CURDATE(), lp.most_recent_order) AS recency_days,
        lp.frequency,
        lp.monetary_value,
        NTILE(5) OVER (ORDER BY DATEDIFF(CURDATE(), lp.most_recent_order) DESC) AS R_Score,
        NTILE(5) OVER (ORDER BY lp.frequency ASC) AS F_Score,
        NTILE(5) OVER (ORDER BY lp.monetary_value ASC) AS M_Score
    FROM LastPurchase lp
)
SELECT 
    c.cust_id,
    c.cust_name,
    c.region,
    rs.recency_days,
    rs.frequency,
    rs.monetary_value,
    (rs.R_Score + rs.F_Score + rs.M_Score) AS total_rfm_score,
    CASE 
        WHEN (rs.R_Score + rs.F_Score + rs.M_Score) >= 13 THEN 'CHAMPIONS'
        WHEN (rs.R_Score + rs.F_Score + rs.M_Score) BETWEEN 9 AND 12 THEN 'LOYAL_CUSTOMERS'
        WHEN (rs.R_Score + rs.F_Score + rs.M_Score) BETWEEN 5 AND 8 THEN 'AT_RISK'
        ELSE 'LOST_CUSTOMERS'
    END AS customer_segment,
    RANK() OVER (PARTITION BY c.region ORDER BY rs.monetary_value DESC) AS regional_rank
FROM RFM_Scores rs
JOIN Customers c ON rs.cust_id = c.cust_id;
