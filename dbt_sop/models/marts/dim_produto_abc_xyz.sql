WITH metricas_sku AS (
    SELECT
        m.sku_id,
        SUM(m.demanda_real) AS demanda_total_ano,
        SUM(m.demanda_real * p.preco_venda) AS receita_potencial_ano,
        AVG(m.demanda_real) AS media_demanda_diaria,
        STDDEV_SAMP(m.demanda_real) AS desvio_padrao_diario
    FROM {{ ref('stg_movimentacao_diaria') }} m
    INNER JOIN {{ ref('stg_produtos') }} p
        ON m.sku_id = p.sku_id
    GROUP BY m.sku_id
),
pareto_e_variabilidade AS (
    SELECT
        sku_id,
        demanda_total_ano,
        receita_potencial_ano,
        SUM(receita_potencial_ano) OVER (
            ORDER BY receita_potencial_ano DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) / SUM(receita_potencial_ano) OVER () AS pct_acumulado_receita,
        SAFE_DIVIDE(desvio_padrao_diario, media_demanda_diaria) AS coef_variacao
    FROM metricas_sku
)
SELECT
    p.sku_id,
    p.nome_produto,
    p.categoria,
    p.fornecedor,
    p.custo_unitario,
    p.preco_venda,
    p.margem_bruta_pct,
    p.lead_time_contratado_dias,
    p.estoque_seguranca_dias,
    ROUND(pv.receita_potencial_ano, 2) AS receita_potencial_ano,
    ROUND(pv.coef_variacao, 4) AS coef_variacao,
    CASE
        WHEN pv.pct_acumulado_receita <= 0.80 THEN 'A'
        WHEN pv.pct_acumulado_receita <= 0.95 THEN 'B'
        ELSE 'C'
    END AS classe_abc,
    CASE
        WHEN pv.coef_variacao <= 0.50 THEN 'X'
        WHEN pv.coef_variacao <= 1.00 THEN 'Y'
        ELSE 'Z'
    END AS classe_xyz,
    CONCAT(
        CASE
            WHEN pv.pct_acumulado_receita <= 0.80 THEN 'A'
            WHEN pv.pct_acumulado_receita <= 0.95 THEN 'B'
            ELSE 'C'
        END,
        CASE
            WHEN pv.coef_variacao <= 0.50 THEN 'X'
            WHEN pv.coef_variacao <= 1.00 THEN 'Y'
            ELSE 'Z'
        END
    ) AS matriz_abc_xyz
FROM {{ ref('stg_produtos') }} p
LEFT JOIN pareto_e_variabilidade pv
    ON p.sku_id = pv.sku_id
