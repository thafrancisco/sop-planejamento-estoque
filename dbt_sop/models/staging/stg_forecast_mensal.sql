SELECT
    CAST(ano_mes AS STRING) AS ano_mes,
    CAST(local_id AS STRING) AS local_id,
    CAST(sku_id AS STRING) AS sku_id,
    CAST(qtd_forecast AS INT64) AS qtd_forecast
FROM {{ source('bronze', 'fct_forecast_mensal') }}
