SELECT
    CAST(sku_id AS STRING) AS sku_id,
    CAST(nome_produto AS STRING) AS nome_produto,
    CAST(categoria AS STRING) AS categoria,
    CAST(fornecedor AS STRING) AS fornecedor,
    CAST(custo_unitario AS NUMERIC) AS custo_unitario,
    CAST(preco_venda AS NUMERIC) AS preco_venda,
    ROUND(SAFE_DIVIDE(preco_venda - custo_unitario, preco_venda), 4) AS margem_bruta_pct,
    CAST(lead_time_contratado_dias AS INT64) AS lead_time_contratado_dias,
    CAST(estoque_seguranca_dias AS INT64) AS estoque_seguranca_dias
FROM {{ source('bronze', 'dim_produtos') }}
