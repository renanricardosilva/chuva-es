# 7. Mapas e painel

## O painel no Power BI

O painel atende às histórias de usuário 1, 2 e 3 (capítulo 1) em duas páginas:

- **Página 1:** em que meses chove mais e menos, no estado e em cada região (chuva média mensal, os três meses mais chuvosos e mais secos, a chuva anual por região).
- **Página 2:** cada ano comparado com a média do período, mês a mês e no acumulado, com a anomalia em destaque.

### Decisões de visualização

- **"Média do período", e não "normal"** (capítulo 4).
- **Âmbar marca "seco" e azul marca "chuvoso"** em todo o painel e nos mapas; a anomalia fica neutra entre −10% e +10%.
- **Um eixo só:** as colunas do ano e a média como linha tracejada. Um eixo secundário daria a impressão de escalas iguais onde não são.
- **Lacunas visíveis:** um mês sem dado aparece vazio, e não some do eixo.
- **Limites no botão ⓘ:** os limites dos dados ficam num botão de informação, e não em texto fixo na tela.
- **Cabeçalho padrão** para a futura plataforma: "[Tema] do ES · [pergunta que a página responde]" e "Dados: [fonte] ([período])".

### Por dentro do arquivo

- **Projeto `.pbip`**, com o modelo em **TMDL** (texto): o Git mostra exatamente o que mudou num visual ou numa medida. O arquivo de dados (`cache.abf`) e as configurações locais ficam fora do Git.
- **O painel só lê tabelas prontas do contrato** (`marts`, capítulo 9), desde a Sprint 8. As medidas em DAX fazem pouco além de somar e formatar.
- **Um defeito silencioso:** o conector de PostgreSQL não lista views materializadas, e o painel deixou de atualizar quando uma view virou materializada ([ADR 0007](../decisoes/0007-mapas-no-qgis.md#revisão-17122026-o-power-bi-e-a-view-materializada)). O defeito ficou escondido de 12/12 a 17/12, porque os dados guardados no arquivo continuavam aparecendo. A lição virou regra: **depois de mudar uma view que o painel usa, atualizar o painel**.

## O climograma: quando dois eixos são honestos

A regra do painel é um eixo só. O climograma do [notebook 05](../../notebooks/05-climograma.ipynb) tem dois, chuva e temperatura, e não a contradiz: as escalas são **amarradas** (2 mm = 1 °C), e a posição da linha sobre as colunas tem significado, que é marcar os meses secos (capítulo 4).

Na revisão da figura, os traços do eixo da temperatura, soltos ao lado dos números, pareciam um **sinal de menos**: "−30". Nenhum teste automático acharia isso. Uma figura precisa ser lida por alguém que não a desenhou.

## O mapa da primavera: duas perguntas, dois mapas

O [notebook 07](../../notebooks/07-mapa-primavera-2026.ipynb) mostra, por município, a primavera de 2026 contra a média de 1998 a 2025, com a grade do capítulo 10. São dois mapas lado a lado: **quanto choveu** e **em quantos dias**. Juntos, eles contam o que nenhum contaria sozinho: no estado, choveu 12% menos, em mais dias.

- **As mesmas cores nos dois**, do âmbar ao azul, com a mesma ideia: menos ou mais que o normal.
- **A dúvida aparece no mapa.** Quatro municípios que destoam dos vizinhos e do próprio histórico estão hachurados: "a conferir". Escondê-los ou pintá-los como os outros seria pior.
- **Toda marca tem legenda.** A primeira versão não explicava a hachura nem as linhas pretas e brancas.

### Alguém de fora precisa ler

Uma pessoa que não participou do desenho entendeu os mapas, as cores e as porcentagens, mas não o subtítulo:

| Versão | Subtítulo |
|---|---|
| Antes | De 22/09 a 21/12, contra a média de 1998 a 2025. No estado: 353 mm (normal: 401) e 38 dias com chuva (normal: 34). |
| Depois | No estado, em média, choveu 353 mm em 38 dias. O normal para a época são 401 mm em 34 dias. |

Os números são os mesmos. Mudou a frase: uma ideia de cada vez, sem parênteses, e o período foi para o rodapé. Quem fez o mapa não via o problema, porque já sabia o que estava escrito.

## Os mapas no QGIS

Três mapas ([ADR 0007](../decisoes/0007-mapas-no-qgis.md)):

1. **A rede de estações:** a Noroeste, a microrregião mais seca, não tem nenhuma estação operante, e o Norte tem uma estação operante para 14 mil km².
2. **A chuva média anual por região:** chove até 60% mais na serra central do que no noroeste.
3. **A anomalia de um ano**, parametrizada pelo ano (variável do projeto `@ano_mapa`), publicada para 2015 (−40% no estado).

### Por que mapa por região, e não superfície interpolada

Com 13 estações para 46 mil km² e muito relevo, uma superfície contínua (IDW, krigagem) inventaria detalhes que os dados não sustentam. O mapa pinta cada região com a mesma média do painel e mostra o valor de cada estação ao lado. A variação dentro de uma região (até 380 mm por ano entre estações do Litoral Sul) fica visível nesses valores.

### As escolhas técnicas

- **Regiões dissolvidas no banco** (`ST_Union` dos municípios), sem as ilhas oceânicas de Trindade e Martim Vaz, que esticavam o mapa por 1.100 km de oceano.
- **Projeção SIRGAS 2000 / UTM 24S** (EPSG:31984): em metros, adequada para medir e desenhar o ES.
- **Conexão por serviço** (`service='chuva_es'`): o projeto não guarda senha, host nem porta; a senha fica no perfil do Windows.
- **Cada título diz o achado**, e não só o tema ("Chove até 60% mais na serra central...").
- **Classes de limites redondos**, e não por quantis: são mais fáceis de ler e de comparar entre mapas.
- **Um estilo e um tema do mapa por layout**, para que mexer num mapa não quebre o outro.
- **Projeto salvo em `.qgs`** (XML), que o Git consegue comparar. Regra prática: **fechar o QGIS antes de qualquer comando do Git que troca arquivos**.

> **Para fixar.** Por que a Central Sul aparece sem cor no mapa da chuva média, em vez de zero?
>
> *Resposta:* porque não tem estação. Dado ausente é `NULL`, e não zero. Já a contagem de estações operantes de uma região sem nenhuma é zero, porque contar nada dá zero.
