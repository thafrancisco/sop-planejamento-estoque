SELECT
    PARSE_DATE('%Y-%m-%d', CAST(data AS STRING)) AS data_movimentacao,
    CAST(ano_mes AS STRING) AS ano_mes,
    CAST(local_id AS STRING) AS local_id,
    CAST(sku_id AS STRING) AS sku_id,
    CAST(estoque_inicial AS INT64) AS estoque_inicial,
    CAST(qtd_entrada_compra AS INT64) AS qtd_entrada_compra,
    CAST(demanda_real AS INT64) AS demanda_real,
    CAST(qtd_vendida AS INT64) AS qtd_vendida,
    CAST(qtd_ruptura AS INT64) AS qtd_ruptura,
    CAST(estoque_final AS INT64) AS estoque_final,
    CAST(flag_ruptura AS INT64) AS flag_ruptura
FROM {{ source('bronze', 'fct_movimentacao_diaria') }}
