WITH base_diaria AS (
    SELECT
        m.data_movimentacao,
        m.ano_mes,
        m.local_id,
        m.sku_id,
        m.estoque_inicial,
        m.qtd_entrada_compra,
        m.demanda_real,
        m.qtd_vendida,
        m.qtd_ruptura,
        m.estoque_final,
        m.flag_ruptura,
        p.custo_unitario,
        p.preco_venda,
        p.lead_time_contratado_dias,
        p.estoque_seguranca_dias,
        AVG(m.demanda_real) OVER (
            PARTITION BY m.local_id, m.sku_id
            ORDER BY m.data_movimentacao
            ROWS BETWEEN 29 PRECEDING AND CURRENT ROW
        ) AS media_movel_demanda_30d
    FROM {{ ref('stg_movimentacao_diaria') }} m
    INNER JOIN {{ ref('stg_produtos') }} p
        ON m.sku_id = p.sku_id
)
SELECT
    data_movimentacao,
    ano_mes,
    local_id,
    sku_id,
    estoque_inicial,
    qtd_entrada_compra,
    demanda_real,
    qtd_vendida,
    qtd_ruptura,
    estoque_final,
    flag_ruptura,
    CASE WHEN flag_ruptura = 0 THEN 1 ELSE 0 END AS flag_osa_disponivel,
    ROUND(estoque_final * custo_unitario, 2) AS valor_estoque_custo,
    ROUND(qtd_vendida * preco_venda, 2) AS receita_realizada,
    ROUND(qtd_vendida * (preco_venda - custo_unitario), 2) AS margem_realizada,
    ROUND(qtd_ruptura * preco_venda, 2) AS receita_perdida_ruptura,
    ROUND(SAFE_DIVIDE(estoque_final, NULLIF(media_movel_demanda_30d, 0)), 1) AS doi_dias,
    CASE
        WHEN SAFE_DIVIDE(estoque_final, NULLIF(media_movel_demanda_30d, 0)) < estoque_seguranca_dias THEN 'Risco de Ruptura'
        WHEN SAFE_DIVIDE(estoque_final, NULLIF(media_movel_demanda_30d, 0)) > 60 THEN 'Excesso / Encalhe'
        ELSE 'Saudável'
    END AS status_cobertura
FROM base_diaria
