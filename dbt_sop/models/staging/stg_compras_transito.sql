SELECT
    CAST(pedido_compra_id AS STRING) AS pedido_compra_id,
    CAST(local_id AS STRING) AS local_id,
    CAST(sku_id AS STRING) AS sku_id,
    CAST(fornecedor AS STRING) AS fornecedor,
    PARSE_DATE('%Y-%m-%d', CAST(data_emissao AS STRING)) AS data_emissao,
    PARSE_DATE('%Y-%m-%d', CAST(data_prevista_entrega AS STRING)) AS data_prevista_entrega,
    PARSE_DATE('%Y-%m-%d', CAST(data_real_entrega AS STRING)) AS data_real_entrega,
    DATE_DIFF(
        PARSE_DATE('%Y-%m-%d', CAST(data_real_entrega AS STRING)),
        PARSE_DATE('%Y-%m-%d', CAST(data_emissao AS STRING)),
        DAY
    ) AS lead_time_real_dias,
    CAST(dias_atraso AS INT64) AS dias_atraso,
    CAST(qtd_pedida AS INT64) AS qtd_pedida,
    CAST(status_entrega AS STRING) AS status_entrega
FROM {{ source('bronze', 'fct_compras_transito') }}
