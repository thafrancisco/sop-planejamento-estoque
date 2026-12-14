import os
import numpy as np
import pandas as pd

# Configuração de reprodutibilidade e diretório de saída
np.random.seed(42)
OUTPUT_DIR = "dados"
os.makedirs(OUTPUT_DIR, exist_ok=True)

# 1. DIMENSÃO DE PRODUTOS (60 SKUs)
categorias = {
    "Skincare": {"custo": (25, 85), "margem": 1.65, "demanda_base": (18, 45)},
    "Maquiagem": {"custo": (15, 60), "margem": 1.75, "demanda_base": (12, 35)},
    "Perfumaria": {"custo": (70, 220), "margem": 1.80, "demanda_base": (5, 15)},
    "Cabelos": {"custo": (18, 55), "margem": 1.55, "demanda_base": (15, 40)},
}

fornecedores = ["Fornecedor Alpha", "Fornecedor Beta", "Fornecedor Gama", "Fornecedor Delta"]
produtos = []

for i in range(1, 61):
    cat = list(categorias.keys())[i % 4]
    cfg = categorias[cat]
    custo = round(np.random.uniform(*cfg["custo"]), 2)
    preco = round(custo * cfg["margem"], 2)
    fornecedor = fornecedores[i % 4]
    lead_time = int(np.random.choice([5, 7, 10, 14]))
    demanda_media = np.random.randint(*cfg["demanda_base"])

    produtos.append({
        "sku_id": f"SKU-{i:03d}",
        "nome_produto": f"{cat} Linha {chr(65 + (i % 6))} - Vol {i}",
        "categoria": cat,
        "fornecedor": fornecedor,
        "custo_unitario": custo,
        "preco_venda": preco,
        "lead_time_contratado_dias": lead_time,
        "estoque_seguranca_dias": int(np.ceil(lead_time * 0.5)),
        "demanda_diaria_base": demanda_media,
    })

df_produtos = pd.DataFrame(produtos)

# 2. CALENDÁRIO E SAZONALIDADE (2026)
datas = pd.date_range(start="2026-01-01", end="2026-12-31", freq="D")
locais = [
    {"local_id": "CD-SP", "fator_volume": 1.0},
    {"local_id": "LOJA-01", "fator_volume": 0.45},
    {"local_id": "LOJA-02", "fator_volume": 0.35},
]

def fator_sazonal(data):
    mes = data.month
    dia_semana = data.dayofweek
    fator = 1.0
    if mes == 11:  # Black Friday
        fator *= 1.45
    elif mes == 12:  # Natal
        fator *= 1.35
    elif mes in [1, 2]:  # Pós-festas
        fator *= 0.85
    if dia_semana in [4, 5]:  # Sexta e Sábado
        fator *= 1.20
    return fator

# 3. SIMULAÇÃO DIÁRIA DE ESTOQUE, VENDAS, RUPTURA E COMPRAS
movimentacoes = []
pedidos_compra = []
pedido_seq = 1

for local in locais:
    local_id = local["local_id"]
    fator_loc = local["fator_volume"]

    for _, prod in df_produtos.iterrows():
        sku = prod["sku_id"]
        demanda_base = prod["demanda_diaria_base"] * fator_loc
        lt_contratado = prod["lead_time_contratado_dias"]
        es_dias = prod["estoque_seguranca_dias"]

        # Estoque inicial dimensionado para 20 dias de cobertura
        estoque_atual = int(np.ceil(demanda_base * 20))
        entregas_pendentes = []  # lista de tuplas (data_chegada, qtd)

        for data in datas:
            # Recebimento de pedidos programados para hoje
            qtd_entrada = sum(q for dt, q in entregas_pendentes if dt == data)
            entregas_pendentes = [(dt, q) for dt, q in entregas_pendentes if dt > data]

            estoque_inicio_dia = estoque_atual + qtd_entrada

            # Demanda real do dia com ruído estocástico e sazonalidade
            lambda_dia = max(0.5, demanda_base * fator_sazonal(data))
            demanda_real = int(np.random.poisson(lambda_dia))

            # Atendimento da venda vs. Ruptura (OSA)
            qtd_vendida = min(estoque_inicio_dia, demanda_real)
            qtd_ruptura = max(0, demanda_real - qtd_vendida)
            estoque_fim_dia = estoque_inicio_dia - qtd_vendida

            movimentacoes.append({
                "data": data.strftime("%Y-%m-%d"),
                "ano_mes": data.strftime("%Y-%m"),
                "local_id": local_id,
                "sku_id": sku,
                "estoque_inicial": estoque_inicio_dia,
                "qtd_entrada_compra": qtd_entrada,
                "demanda_real": demanda_real,
                "qtd_vendida": qtd_vendida,
                "qtd_ruptura": qtd_ruptura,
                "estoque_final": estoque_fim_dia,
                "flag_ruptura": 1 if qtd_ruptura > 0 else 0,
            })

            # Política de Reposição (Ponto de Pedido = Demanda durante LT + Estoque de Segurança)
            qtd_em_transito = sum(q for _, q in entregas_pendentes)
            posicao_estoque = estoque_fim_dia + qtd_em_transito
            ponto_pedido = int(np.ceil(demanda_base * (lt_contratado + es_dias)))

            if posicao_estoque <= ponto_pedido:
                # Lote econômico simplificado (cobertura de 25 dias)
                qtd_pedida = int(np.ceil(demanda_base * 25))
                data_prevista = data + pd.Timedelta(days=lt_contratado)

                # Anomalia: Fornecedor Delta sofre atrasos frequentes
                atraso = 0
                if prod["fornecedor"] == "Fornecedor Delta" and np.random.rand() < 0.45:
                    atraso = int(np.random.randint(5, 13))
                elif np.random.rand() < 0.10:
                    atraso = int(np.random.randint(1, 4))

                data_real = data_prevista + pd.Timedelta(days=atraso)
                entregas_pendentes.append((data_real, qtd_pedida))

                pedidos_compra.append({
                    "pedido_compra_id": f"PO-{pedido_seq:05d}",
                    "local_id": local_id,
                    "sku_id": sku,
                    "fornecedor": prod["fornecedor"],
                    "data_emissao": data.strftime("%Y-%m-%d"),
                    "data_prevista_entrega": data_prevista.strftime("%Y-%m-%d"),
                    "data_real_entrega": data_real.strftime("%Y-%m-%d"),
                    "dias_atraso": atraso,
                    "qtd_pedida": qtd_pedida,
                    "status_entrega": "Atrasado" if atraso > 0 else "No Prazo",
                })
                pedido_seq += 1

            estoque_atual = estoque_fim_dia

df_mov = pd.DataFrame(movimentacoes)
df_compras = pd.DataFrame(pedidos_compra)

# 4. TABELA DE FORECAST COMERCIAL MENSAL (Com viés por categoria)
df_forecast = (
    df_mov.groupby(["ano_mes", "local_id", "sku_id"], as_index=False)["demanda_real"]
    .sum()
    .merge(df_produtos[["sku_id", "categoria"]], on="sku_id")
)

def gerar_forecast(row):
    real = row["demanda_real"]
    cat = row["categoria"]
    ruido = np.random.uniform(0.92, 1.08)
    if cat == "Skincare":
        # Subestimação crônica -> provoca ruptura
        return int(np.round(real * 0.80 * ruido))
    elif cat == "Perfumaria":
        # Superestimação crônica -> provoca excesso de estoque
        return int(np.round(real * 1.35 * ruido))
    return int(np.round(real * ruido))

df_forecast["qtd_forecast"] = df_forecast.apply(gerar_forecast, axis=1)
df_forecast = df_forecast[["ano_mes", "local_id", "sku_id", "qtd_forecast"]]

# 5. EXPORTAÇÃO DAS 4 TABELAS (CAMADA BRONZE)
df_produtos.drop(columns=["demanda_diaria_base"]).to_csv(f"{OUTPUT_DIR}/dim_produtos.csv", index=False)
df_mov.to_csv(f"{OUTPUT_DIR}/fct_movimentacao_diaria.csv", index=False)
df_compras.to_csv(f"{OUTPUT_DIR}/fct_compras_transito.csv", index=False)
df_forecast.to_csv(f"{OUTPUT_DIR}/fct_forecast_mensal.csv", index=False)

print("Bases geradas com sucesso na pasta 'dados/':")
print(f"- dim_produtos.csv: {len(df_produtos)} registros")
print(f"- fct_movimentacao_diaria.csv: {len(df_mov)} registros")
print(f"- fct_compras_transito.csv: {len(df_compras)} registros")
print(f"- fct_forecast_mensal.csv: {len(df_forecast)} registros")
