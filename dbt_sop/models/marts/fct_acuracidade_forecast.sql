WITH vendas_mensais AS (
    SELECT
        ano_mes,
        local_id,
        sku_id,
        SUM(demanda_real) AS demanda_real_mes,
        SUM(qtd_vendida) AS qtd_vendida_mes,
        SUM(qtd_ruptura) AS qtd_ruptura_mes,
        AVG(CASE WHEN flag_ruptura = 0 THEN 1.0 ELSE 0.0 END) AS osa_pct
    FROM {{ ref('stg_movimentacao_diaria') }}
    GROUP BY ano_mes, local_id, sku_id
)
SELECT
    f.ano_mes,
    f.local_id,
    f.sku_id,
    f.qtd_forecast,
    v.demanda_real_mes,
    v.qtd_vendida_mes,
    v.qtd_ruptura_mes,
    ROUND(v.osa_pct, 4) AS osa_pct,
    (f.qtd_forecast - v.demanda_real_mes) AS erro_forecast_unidades,
    ROUND(SAFE_DIVIDE(ABS(f.qtd_forecast - v.demanda_real_mes), NULLIF(v.demanda_real_mes, 0)), 4) AS mape_pct,
    ROUND(SAFE_DIVIDE(f.qtd_forecast - v.demanda_real_mes, NULLIF(v.demanda_real_mes, 0)), 4) AS bias_pct
FROM {{ ref('stg_forecast_mensal') }} f
INNER JOIN vendas_mensais v
    ON f.ano_mes = v.ano_mes
    AND f.local_id = v.local_id
    AND f.sku_id = v.sku_id
