# S&OP e Gestão de Estoques (End-to-End BI)

Solução de Business Intelligence para o planejamento de vendas e operações de uma rede de beleza com um centro de distribuição e duas lojas. Une demanda, estoque, previsão e compras para responder onde se perde venda, por quê e quanto é preciso investir para repor.

> Projeto de portfólio com **dados sintéticos** de 2026, gerados em Python.

## 1. Problema de negócio e solução

Ruptura de estoque, previsão enviesada e atraso de fornecedor costumam ser analisados em planilhas separadas. Isso dificulta priorizar o que comprar primeiro.

O projeto cria um fluxo único que:

- consolida movimentação diária, previsão mensal e pedidos de compra de 60 SKUs;
- classifica os produtos em ABC-XYZ e calcula cobertura, disponibilidade (OSA) e venda perdida;
- entrega um painel em 3 páginas, com um simulador de reabastecimento.

## 2. Arquitetura e tecnologias

```
[Python: geração das bases] → [Google BigQuery] → [dbt: staging e marts] → [Power BI (PBIP): TMDL + DAX]
```

- **Python** (`python/`): `gerar_dados_sop.py` cria as bases de produtos, movimentação, previsão e compras, com semente fixa para reprodução.
- **dbt** (`dbt_sop/`): camada de staging para tipagem e camada de marts com `fct_sop_diario`, `fct_acuracidade_forecast` e `dim_produto_abc_xyz`.
- **Power BI** (`powerbi/`): modelo dimensional, medidas DAX, parâmetros What-If e relatório versionados em PBIP.

## 3. Estrutura do painel

### Visão Executiva
Receita, margem, perda por ruptura, acuracidade e viés da previsão.

![Visão Executiva](imagens/visao_executiva.PNG)

### Ruptura e Fornecedores
Matriz ABC-XYZ, entregas no prazo por fornecedor e SKUs críticos.

![Ruptura e Fornecedores](imagens/ruptura.PNG)

### Simulador de Compras
Ponto de pedido, necessidade de compra e investimento conforme atraso extra e variação da demanda.

![Simulador de Compras](imagens/simulador.PNG)

## 4. Principais achados

- **Resultado:** R$ 93,4 milhões de receita, 40,9% de margem e R$ 1,4 milhão em vendas perdidas por ruptura.
- **Um fornecedor concentra o problema:** o Fornecedor Delta responde por cerca de 89% da venda perdida. Ele entrega no prazo em cerca de 50% dos pedidos, contra 88% a 91% dos demais, com atraso médio próximo de 4 dias.
- **Categoria mais afetada:** Cabelos, atendida só pelo Delta, soma R$ 1,24 milhão da venda perdida.
- **Previsão:** acuracidade de 84,3% e viés geral de +3,7%, que esconde desvios opostos: Perfumaria superestimada (+34,9%) e Skincare subestimada (-20%).
- **Reposição:** no cenário base, são cerca de 6,9 mil unidades e R$ 294 mil, dos quais cerca de R$ 110 mil em itens do Delta.

## 5. Recomendações

1. **Plano de ação com o Fornecedor Delta:** acordo de nível de serviço, acompanhamento semanal do prazo e avaliação de um segundo fornecedor para Cabelos.
2. **Estoque de segurança temporário** para os SKUs A do Delta, enquanto o prazo não se estabiliza.
3. **Revisar a previsão por categoria**, reduzindo a de Perfumaria e elevando a de Skincare.
4. **Priorizar a compra pela venda em risco**, começando pelos SKUs do topo da tabela diagnóstica.

## 6. Como executar

```bash
pip install numpy pandas
python python/gerar_dados_sop.py
```

1. Carregue os CSVs de `dados/` no BigQuery.
2. Configure o seu `profiles.yml` e rode `dbt run` dentro de `dbt_sop/`.
3. Abra `powerbi/dash sop.pbip` no Power BI Desktop, ajuste a conexão para o seu projeto do BigQuery e clique em **Atualizar**.

## 7. Estrutura do repositório

```
sop-planejamento-estoque/
├── dados/          # bases CSV
├── dbt_sop/        # modelos staging e marts
├── imagens/        # telas do painel
├── powerbi/        # dash sop.pbip, Report e SemanticModel
├── python/         # geração das bases
├── .gitignore
└── README.md
```
