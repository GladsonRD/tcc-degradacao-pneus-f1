# Degradação de pneus na Fórmula 1 — 2024

Análise da degradação dos pneus nas cinco primeiras corridas da temporada 2024
de Fórmula 1 (Bahrein, Arábia Saudita, Austrália, Japão e China), a partir da
cronometragem oficial da FIA lida pela biblioteca [FastF1](https://docs.fastf1.dev).

O projeto mede quanto cada composto perde de ritmo por volta, estima a perda de
tempo de um pit stop, calcula a janela ideal de parada e compara três métodos de
previsão do tempo de volta. No fim, gera um relatório HTML pronto para leitura.

## O que é gerado

Tudo vai para a pasta `resultados/` do projeto. O relatório fica em
`resultados/relatorio.html`, e os CSVs e gráficos em `resultados/saida/`.

| Arquivo | Conteúdo |
| --- | --- |
| `relatorio.html` | Relatório completo, com gráficos embutidos. Arquivo único e autocontido. |
| `grafico1_degradacao.*` | Perda de ritmo ao longo da vida do pneu (SVG e PNG). |
| `grafico2_degradacao_por_corrida.*` | Degradação de cada stint, corrida a corrida. |
| `grafico3_comparacao_modelos.*` | Erro médio de cada método de previsão. |
| 26 arquivos `.csv` | Todas as tabelas: filtros, estatísticas, coeficientes dos modelos, previsão, perda no pit e dados por stint. |

Os gráficos saem em dois formatos: **SVG** para o relatório (nítido em qualquer
zoom) e **PNG** para colar no texto do TCC.

## Pré-requisitos

- [Docker](https://docs.docker.com/get-docker/) com Docker Compose.
- Uma **assinatura F1 TV**. Desde 2025 a Fórmula 1 exige login para acessar os
  dados de cronometragem. Sem credenciais válidas, a API responde `HTTP 401` e o
  script falha na coleta.

**Você não precisa ter o uv instalado.** A imagem traz o binário dele pronto, e
o `docker compose build` resolve tudo. O uv só é necessário se você for rodar
sem Docker, ou mexer nas dependências.

## Configuração

1. Copie o arquivo de exemplo e preencha suas credenciais:

   ```bash
   cp .env.example .env
   ```

2. Abra o `.env` e troque `F1_USERNAME` e `F1_PASSWORD` pelo e-mail e pela senha
   da sua conta F1 TV.

### Variáveis do `.env`

| Variável | Padrão | Para que serve |
| --- | --- | --- |
| `F1_USERNAME` | — | E-mail da conta F1 TV. |
| `F1_PASSWORD` | — | Senha da conta F1 TV. |
| `FASTF1_AUTH_METHOD` | `password` | Método de login: `password` ou `browser`. |
| `CACHE_F1` | `/cache/fastf1-cache` | Onde o FastF1 guarda os dados baixados. |
| `SAIDA` | `/resultados/saida` | Onde os CSVs e os gráficos são gravados. |
| `RELATORIO` | `/resultados/relatorio.html` | Caminho do relatório HTML. |

O `.env` está no `.gitignore` e no `.dockerignore`, então a senha não entra no
repositório nem na imagem.

## Execução

```bash
docker compose run --rm tcc
```

Os arquivos aparecem na pasta `resultados/` assim que a execução termina:

```bash
xdg-open resultados/relatorio.html
```

A primeira execução baixa os dados das cinco corridas e leva cerca de um minuto.
O cache e o token de login ficam num volume do Docker chamado `cache`, então as
execuções seguintes terminam em cerca de 12 segundos.

### Apagar o cache

Para baixar tudo de novo, do zero:

```bash
docker compose down -v
```

Isso apaga o cache e o token de login, mas não mexe na pasta `resultados/`.

### Gerar só o relatório

Se os CSVs já existem e você quer apenas refazer o HTML, sem baixar nada:

```bash
docker compose run --rm tcc python src/relatorio.py /resultados/saida
```

### Rodar sem Docker

Esse caminho exige o [uv](https://docs.astral.sh/uv/) na sua máquina:

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
```

Ele mesmo baixa o Python 3.12, se faltar. Depois, cria o ambiente e instala as
dependências na versão exata do `uv.lock`:

```bash
uv sync --locked
```

```bash
uv run --env-file .env python src/main.py
```

Fora do Docker, os caminhos do `.env` apontam para pastas do container. Prefira
definir os seus:

```bash
CACHE_F1=cache_f1 SAIDA=resultados/saida RELATORIO=resultados/relatorio.html \
  uv run --env-file .env python src/main.py
```

### Mexer nas dependências

```bash
uv add nome-do-pacote
```

O comando atualiza o `pyproject.toml` e o `uv.lock`. Depois, refaça a imagem com
`docker compose build`.

Se precisar de um `requirements.txt` para outra ferramenta:

```bash
uv export --format requirements-txt --no-hashes > requirements.txt
```

## Estrutura

```
.
├── src/
│   ├── main.py          # Pipeline: coleta, limpeza, modelos e gráficos
│   └── relatorio.py     # Monta o relatorio.html a partir dos CSVs
├── pyproject.toml       # Dependências do projeto
├── uv.lock              # Versões exatas, resolvidas pelo uv
├── Dockerfile           # Imagem Python 3.12 com uv, usuário sem privilégios de root
├── docker-compose.yml   # Volume `cache` + pasta ./resultados
├── .env.example         # Modelo de configuração
└── resultados/          # Gerado pela execução (fora do Git)
    ├── relatorio.html   # Relatório
    └── saida/           # CSVs e gráficos
```

O cache do FastF1 e o token de login ficam no volume `cache`, gerenciado pelo
Docker, fora da pasta do projeto.

O `src/main.py` é dividido em sete seções numeradas, na ordem em que rodam: coleta,
limpeza, estatística descritiva, análise por stint, perda no pit, gráficos e
relatório.

## Metodologia, em resumo

1. As voltas das cinco corridas vêm da cronometragem oficial.
2. Sete filtros removem voltas de box, bandeira amarela, pneus de chuva, a volta
   de largada e tempos acima de 107% da mediana da corrida.
3. O tempo de cada volta é corrigido pelo combustível restante, a 0,03 s por volta.
4. Em cada stint com 10 voltas ou mais, a degradação é a inclinação da reta
   ajustada por mínimos quadrados.
5. A regressão compara compostos com efeito fixo de circuito e erros padrão
   agrupados por piloto.

A seção "Método e limitações" do relatório detalha o que esses números não
sustentam.

## Problemas comuns

**`PermissionError` ao gravar em `/resultados` ou `/cache`**
A pasta `resultados/` ficou com o dono errado. Corrija com:

```bash
sudo chown -R "$USER" resultados
```

Se o erro for em `/cache`, recrie o volume com `docker compose down -v`.

**`fastf1.core.DataNotLoadedError` com vários `Failed to load ... data!` antes**
O login falhou e a API retornou `HTTP 401`. Confira `F1_USERNAME` e `F1_PASSWORD`
no `.env` e se a assinatura F1 TV está ativa.

**O relatório abre sem os gráficos**
Os SVGs não foram gerados. Rode o `src/main.py` completo uma vez; só o `src/relatorio.py`
não cria gráficos.
