# Campo Minado com Drone

[![versão: entrega-final](https://img.shields.io/badge/vers%C3%A3o-entrega--final-orange)](https://github.com/rafael-guimaraes/campo-minado-aoc/tree/entrega-final)

## Apresentação

**Produto:** Campo Minado com Drone, um jogo de Campo Minado em Assembly MIPS para o simulador MARS.

**Integrantes:** Arthur Sampaio, Guilherme Flaulines, Nichollas Soares, Rafael Augusto, Rafael Moraes.

**Objetivo:** implementar o Campo Minado em MIPS, jogado pelo console do MARS, com uma mecânica a mais: um drone de reconhecimento que revela uma região do tabuleiro uma vez por partida.

**Funcionalidades:**

- Tabuleiro de 8 linhas (1 a 8) por 16 colunas (A a P), com 128 casas, 20 minas e 108 casas seguras.
- Minas sorteadas a cada partida, só na primeira abertura e fora do 3×3 em volta da casa escolhida. A primeira jogada nunca perde e sempre abre uma região.
- Abertura em massa: abrir uma casa sem minas vizinhas abre as vizinhas automaticamente, e isso se repete enquanto surgirem casas sem minas vizinhas.
- Bandeiras, que podem ser colocadas e removidas. Casas com bandeira não podem ser abertas.
- **Drone (escolha criativa do grupo):** na região 3×3 em volta da casa escolhida, abre as casas seguras e marca as minas com bandeira. Pode ser usado uma vez, depois da primeira abertura. Serve como "ajuda" para quando o jogador fica sem jogada segura.
- Validação das jogadas: qualquer entrada fora do formato mostra "Jogada invalida" e o jogo continua.
- Fim de jogo: vitória ao abrir as 108 casas seguras; derrota ao abrir uma mina, com o tabuleiro inteiro revelado; ou saída a qualquer momento com o comando `S`.
- Modo de testes com semente fixa, que repete sempre o mesmo tabuleiro (ver [Testes](#testes)).

## Como executar

**Arquivo principal:** `src/main.asm` (é o único arquivo de código).

**Versão e configurações do MARS:**

- MARS 4.5.
- Configurações padrão. O código usa pseudoinstruções (`li`, `la`, `move`, `blt`, `bgt`, `ble`, `bge`, `seq` e acesso do tipo `lb $t0,mapa($t1)`), então a opção *Settings > Permit extended (pseudo) instructions and formats* precisa estar ligada. Ela já vem ligada.
- A opção *Settings > Delayed branching* deve ficar desligada (padrão).
- O sorteio das minas usa as syscalls 40 e 42, que são próprias do MARS. Por isso o programa não roda no SPIM/QtSPIM.

**Passos para iniciar:**

1. Abrir `src/main.asm` no MARS (*File > Open*).
2. Montar o programa (*Run > Assemble* ou F3).
3. Executar (*Run > Go* ou F5).
4. Digitar cada jogada no painel **Run I/O** e confirmar com Enter.

Também é possível executar pela linha de comando: `java -jar Mars4_5.jar nc src/main.asm`.

**Instruções de interação:**

A cada rodada o programa mostra o tabuleiro e pede uma jogada, lembrando os comandos: `Jogada (A1 abre, FA1 bandeira, DA1 drone, S sai):`. As jogadas são digitadas em **letras maiúsculas e sem espaços**:

| Comando | Exemplo | Ação |
|-|-|-|
| `<coluna><linha>` | `C5` | Abre a casa |
| `F<coluna><linha>` | `FC5` | Coloca ou remove uma bandeira |
| `D<coluna><linha>` | `DC5` | Usa o drone na região 3×3 centrada na casa |
| `S` | `S` | Encerra o jogo |

Como `F` e `D` também são colunas, `F1` abre a casa F1 e `FF1` coloca uma bandeira em F1.

| Símbolo | Significado |
|-|-|
| `#` | Casa fechada |
| `F` | Bandeira |
| `.` | Casa aberta sem minas vizinhas |
| `1` a `8` | Casa aberta com esse número de minas vizinhas |
| `*` | Mina (aparece só na derrota) |

| Mensagem | Quando aparece |
|-|-|
| `Jogada invalida` | Formato inválido, casa já aberta, abrir casa com bandeira, bandeira em casa aberta, drone antes da primeira abertura |
| `Drone ja usado` | Segunda tentativa de usar o drone |
| `BOOM! Voce perdeu.` | Abriu uma mina. O programa encerra. |
| `Voce venceu!` | Abriu as 108 casas seguras. O programa encerra. |
| `Jogo encerrado.` | Comando `S`. O programa encerra. |

## Organização do código

O código está todo em `src/main.asm`, com **261 linhas úteis de instruções MIPS**. A contagem segue o critério do enunciado: uma instrução por linha, pseudoinstrução conta como uma, e não contam comentários, linhas em branco, rótulos, diretivas e declarações de dados.

### Fluxo principal

O programa começa em `main` (linha 45). Se a `semente` for diferente de 0, ele fixa a semente do sorteio com a syscall 40. Depois entra no laço `jogo` (linhas 52–163), que se repete até a partida acabar:

1. Imprime o tabuleiro (`imprimir_tabuleiro`).
2. Lê e valida a jogada (`ler_jogada`). Se ela for inválida, mostra "Jogada invalida" e volta ao início. Se for `S`, vai para `sair` (linha 131).
3. Desvia conforme o tipo de jogada:
   - **Abrir** (`jogada_abrir`, linha 67): recusa a jogada se a casa não estiver fechada. Na primeira abertura, sorteia as minas (`colocar_minas`). Abre a casa; se for mina, vai para `perdeu`. Se não for, chama `expandir_e_conferir`.
   - **Bandeira** (`jogada_bandeira`, linha 90): alterna entre fechada e bandeira. Casa aberta é inválida.
   - **Drone** (`jogada_drone`, linha 102): confere se as minas já foram sorteadas e se ainda há drone. Chama `usar_drone` e depois `expandir_e_conferir`.
4. **Fim de jogo:** `perdeu` (linha 138) abre as 128 casas e mostra a derrota; `venceu` (linha 154) mostra a vitória; `sair` mostra "Jogo encerrado."; os três terminam em `fim` (linha 161), que encerra com a syscall 10.

### Estruturas de dados

| Rótulo | Linha | Tipo | Conteúdo |
|-|-|-|-|
| `semente` | 21 | word | 0 = sorteio diferente a cada execução; outro valor = tabuleiro fixo para testes |
| `mapa` | 22 | 128 bytes | O que existe em cada casa: valor negativo = mina; 0 a 8 = número de minas vizinhas |
| `estado` | 23 | 128 bytes | O que o jogador vê: 0 = fechada; 1 = aberta; 2 = bandeira |
| `buffer` | 28 | string de 16 bytes | Texto digitado pelo jogador (syscall 8), analisado caractere por caractere |
| `minas_prontas` | 29 | word | 0 antes da primeira abertura; 1 depois do sorteio das minas |
| `drones` | 32 | word | Drones restantes (começa em 1) |

**Matriz em vetor.** `mapa` e `estado` são matrizes 8×16 guardadas linha por linha em vetores de 128 bytes: `índice = linha × 16 + coluna` (linha 0–7, coluna 0–15). Como 16 = 2⁴, as conversões usam `srl índice,4` para a linha, `andi índice,15` para a coluna e `sll linha,4` + `add` para montar o índice.

**Minas negativas.** Cada mina sorteada recebe −10 e soma 1 em todas as casas do seu 3×3, inclusive nela mesma. Assim os números das casas seguras ficam prontos sem uma segunda varredura. A mina continua sempre negativa (−10 + 1 + até 8 vizinhas ≤ −1), então basta um `bltz` para reconhecê-la.

### Procedimentos

| Procedimento | Linhas | Entrada | Saída | Função |
|-|-|-|-|-|
| `imprimir_tabuleiro` | 173–230 | — | — | Imprime o cabeçalho e as 8 linhas, escolhendo o símbolo de cada casa a partir de `estado` e `mapa` |
| `colocar_minas` | 242–305 | `$a0` = primeira jogada | — | Sorteia 20 minas sem repetir casas e fora do 3×3 da primeira jogada, e atualiza a contagem das vizinhas |
| `ler_jogada` | 317–372 | — | `$v0` = tipo (0 abrir, 1 bandeira, 2 drone, 3 sair, −1 inválida); `$v1` = índice | Lê a linha digitada e valida comando, coluna, linha e tamanho |
| `expandir_e_conferir` | 384–396 | — | `$v0` = 1 se venceu, 0 se não | Chama `abrir_em_massa` e `contar_abertas`; guarda `$ra` na pilha |
| `abrir_em_massa` | 407–456 | — | — | Abre as vizinhas fechadas de cada casa aberta com valor 0 e repete a varredura até nada mudar |
| `contar_abertas` | 463–477 | — | `$v0` = casas abertas | Conta as casas abertas, para detectar a vitória |
| `usar_drone` | 486–522 | `$a0` = centro | — | No 3×3 em volta do centro, abre as casas seguras e marca as minas com bandeira |

**Ações principais e atualização do estado:** o laço principal atualiza `estado` ao abrir uma casa (linha 81) e ao colocar ou tirar bandeira (linha 98), e atualiza `minas_prontas` e `drones`. `colocar_minas` preenche `mapa`; `abrir_em_massa` e `usar_drone` alteram `estado`; `expandir_e_conferir` decide a vitória.

### Localização dos requisitos técnicos

| Requisito do enunciado | Onde está no código |
|-|-|
| Executar no MARS, com instruções claras | Seção [Como executar](#como-executar) |
| Receber entradas e produzir saídas relacionadas às ações | Leitura da jogada com a syscall 8 em `ler_jogada` (linha 322); tabuleiro impresso com as syscalls 1 e 11 em `imprimir_tabuleiro` (173–230); mensagens com a syscall 4 |
| Decisões e repetições com função real | Decisões: tipo de jogada (linhas 56–57, 63–64), estado da casa (68, 91), mina ou não (83), vitória (86, 116), drone disponível (104, 107). Repetições: laço do jogo (52–163), varredura do tabuleiro (181–228, 411–453, 467–475), laços aninhados no 3×3 vizinho (275–300, 421–449, 490–520), sorteio com nova tentativa (246–303), revelação na derrota (142–145) |
| Armazenar e manipular dados em vetor, matriz ou string | Matrizes `mapa` e `estado` (linhas 22–23) acessadas com `lb`/`sb`; string `buffer` (linha 28) analisada byte a byte (329–362) |
| Pelo menos três procedimentos com responsabilidades claras | 7 procedimentos (tabela acima) |
| Parâmetros, retornos e preservação de registradores | Parâmetro em `$a0` (`colocar_minas`, `usar_drone`); retornos em `$v0`/`$v1` (`ler_jogada`, `contar_abertas`, `expandir_e_conferir`). O laço principal guarda a jogada em `$s0`–`$s2`, que nenhum procedimento altera; os procedimentos usam só registradores temporários `$t`. `$ra` é preservado na pilha em `expandir_e_conferir` |
| Uso justificado da pilha | `expandir_e_conferir` (linhas 385–386 e 394–395): como ele chama `abrir_em_massa` e `contar_abertas`, cada `jal` sobrescreveria `$ra`. O endereço de retorno é guardado na pilha na entrada e restaurado antes do `jr $ra` |
| Tratar entradas inválidas e oferecer forma clara de encerrar | Validação de formato em `ler_jogada` (linhas 358–362) e de estado no laço principal (68, 91, 104, 107), sempre com "Jogada invalida" e sem encerrar; comando `S` (329–334 e 131–136); fim por vitória ou derrota (`fim`, 161–163) |

**Critério de complexidade mínima:** 261 linhas úteis de instruções (mínimo: 100). As ações relacionadas (abrir, bandeira e drone) alteram o mesmo estado (`estado`, `drones`, `minas_prontas`), que muda a cada jogada, e todas manipulam as matrizes `mapa` e `estado`.

## Testes

### Configuração com dados fixos

As minas são sorteadas a cada execução. Para repetir exatamente os testes abaixo:

1. Em `src/main.asm`, linha 21, trocar `semente:    .word 0` por `semente:    .word 3`.
2. Montar (F3) e executar (F5).
3. Usar `A1` como primeira casa aberta, como em todos os testes. O sorteio evita o 3×3 da primeira jogada, então outra casa inicial gera outro tabuleiro.

Com a semente 3 e primeira jogada `A1`, as minas ficam sempre em: D1, I1, J1, D2, N2, N3, E4, H5, J5, K5, E6, L6, N6, C7, H7, N7, O7, E8, J8 e P8.

Voltar a `semente` para 0 antes de jogar normalmente.

Os resultados observados abaixo foram obtidos no MARS 4.5 com a versão final do código e a semente 3.

### Caso 1 — Uso normal

**Objetivo:** verificar bandeira, primeira abertura segura com abertura em massa, drone sobre minas e saída.

| # | Entrada | Ação |
|-|-|-|
| 1 | `FP8` | Coloca bandeira em P8 |
| 2 | `FP8` | Remove a bandeira de P8 |
| 3 | `A1` | Primeira abertura |
| 4 | `DE5` | Drone em volta de E5 |
| 5 | `G3` | Abre uma casa sem minas vizinhas |
| 6 | `S` | Sai do jogo |

**Resultado esperado:** P8 mostra `F` e depois volta a `#`. A1 abre uma região sem perder. O drone marca com `F` as minas do 3×3 de E5 e abre as casas seguras. G3 dispara outra abertura em massa. `S` encerra o programa.

**Resultado observado:**

- Entradas 1 e 2: P8 mostrou `F` e depois voltou a `#`.
- Entrada 3: abriu 26 casas no canto superior esquerdo: 15 com `.` (A1 a B5, C4, C5 e A6 a A8) e 11 com números na borda (C1 = 2, C2 = 2, C3 = 1, D3 = 2, D4 = 1, D5 = 2, B6 = 1, C6 = 1, D6 = 2, B7 = 1, B8 = 1).
- Entrada 4: E4 e E6 passaram a `F`; F4 = 1, E5 = 2, F5 = 2 e F6 = 1 foram abertas (D4, D5 e D6 já estavam abertas).
- Entrada 5: G3 era `.` e a abertura em massa abriu a parte de cima entre as colunas E e M (por exemplo F1 = `.`, H1 = 1, L1 = `.`, M1 = 1 e a linha 4 de G4 a M4 com números), deixando fechadas as minas I1 e J1.
- Entrada 6: apareceu "Jogo encerrado." e o programa terminou.

**Justificativa:** os números batem com as minas. E5 = 2 porque, das 8 vizinhas, só E4 e E6 são minas. F4 = 1 porque a única mina vizinha é E4. O drone marcou exatamente E4 e E6 porque `usar_drone` grava 2 (bandeira) quando `mapa` é negativo e 1 (aberta) quando não é. A1 nunca perde porque `colocar_minas` recusa sorteios no 3×3 da primeira jogada, então A1 vale 0 e dispara a abertura em massa.

### Caso 2 — Entrada inválida

**Objetivo:** verificar a validação de formato, intervalo e estado das casas.

| # | Entrada | Motivo |
|-|-|-|
| 1 | `Q1` | Coluna fora de A–P |
| 2 | `A9` | Linha fora de 1–8 |
| 3 | `a1` | Minúscula não é aceita |
| 4 | `A 1` | Contém espaço |
| 5 | `XA1` | Prefixo de comando inexistente |
| 6 | `DA1` | Drone antes da primeira abertura |
| 7 | `FA1` | Válida: coloca bandeira em A1 |
| 8 | `A1` | Abrir casa com bandeira |
| 9 | `FA1` | Válida: remove a bandeira |
| 10 | `A1` | Válida: primeira abertura |
| 11 | `A1` | Casa já aberta |
| 12 | `FA1` | Bandeira em casa aberta |
| 13 | `S` | Sai do jogo |

**Resultado esperado:** as entradas 1 a 6, 8, 11 e 12 mostram "Jogada invalida" e o tabuleiro não muda. As entradas 7, 9 e 10 são aceitas. O programa não encerra em nenhuma jogada inválida, só no `S`.

**Resultado observado:**

- Entradas 1 a 6: todas mostraram "Jogada invalida" e o tabuleiro continuou todo fechado.
- Entrada 7: A1 passou a `F`. Entrada 8: "Jogada invalida", e a bandeira continuou.
- Entrada 9: A1 voltou a `#`. Entrada 10: A1 foi aberta com a mesma região de 26 casas do Caso 1.
- Entradas 11 e 12: "Jogada invalida" e o tabuleiro não mudou.
- Entrada 13: "Jogo encerrado." Resultado conforme o esperado.

**Justificativa:** `ler_jogada` compara cada caractere com os códigos ASCII de `'A'`–`'P'` e `'1'`–`'8'` e exige o `'\n'` logo depois da linha. Por isso `Q1`, `A9`, `a1` (97 > `'P'` = 80) e `A 1` falham, e `XA1` falha porque o prefixo não é `F` nem `D`. `DA1` falha porque `minas_prontas` ainda vale 0. As entradas 8 e 11 falham no `bnez $s2` de `jogada_abrir` (casa com estado 2 ou 1), e a 12 no `beq $s2,1` de `jogada_bandeira`. Nos dois casos o código desvia para `jogada_invalida`, que volta ao laço sem alterar `estado`.

### Caso 3 — Situação limite

**Objetivo:** verificar o drone no canto do tabuleiro (5 das 9 posições do 3×3 ficam fora do tabuleiro) e o limite de um drone por partida.

| # | Entrada | Ação |
|-|-|-|
| 1 | `A1` | Primeira abertura |
| 2 | `DP8` | Drone no canto inferior direito |
| 3 | `DP8` | Segunda tentativa de usar o drone |
| 4 | `S` | Sai do jogo |

**Resultado esperado:** o drone altera só O7, P7, O8 e P8, sem erro de acesso à memória. As minas viram `F` e as casas seguras são abertas. A segunda tentativa mostra "Drone ja usado" e não muda nada.

**Resultado observado:**

- Entrada 1: a mesma região de 26 casas do Caso 1.
- Entrada 2: só o canto mudou: O7 e P8 passaram a `F`, P7 = 2 e O8 = 3 foram abertas. O resto do tabuleiro continuou igual.
- Entrada 3: "Drone ja usado", sem mudanças no tabuleiro.
- Entrada 4: "Jogo encerrado." Resultado conforme o esperado.

**Justificativa:** em `usar_drone`, as posições com linha ou coluna fora de 0–7 / 0–15 são puladas pelos testes `bltz`/`bge` antes do cálculo do índice. Por isso as 5 posições fora do tabuleiro não acessam a memória. P7 = 2 porque suas vizinhas O7 e P8 são minas. O8 = 3 porque suas vizinhas N7, O7 e P8 são minas. Na segunda tentativa, `drones` vale 0 e o `blez` da linha 107 desvia para `sem_drone`.

### Testes complementares

Também com a semente 3 e `A1` como primeira jogada:

| Situação | Entradas | Resultado observado |
|-|-|-|
| Derrota | `A1`, `D1` | Todas as casas reveladas, minas como `*`, "BOOM! Voce perdeu." e o programa encerrou |
| Derrota após o drone | `A1`, `DE5`, `FE4`, `E4` | O drone marcou E4; a bandeira foi removida; abrir E4 deu "BOOM! Voce perdeu." |
| Vitória | `A1` e depois as outras 107 casas seguras | "Voce venceu!", com as 20 minas ainda fechadas |
| Vitória pelo drone | Todas as casas seguras menos P7 e O8, depois `DP8` | O drone abriu P7 e O8 e apareceu "Voce venceu!" |
| Bandeira e abertura em massa | `FB2`, `A1` | B2 (segura e sem minas vizinhas) continuou `F`; a abertura em massa contornou a casa |
| Coluna F × bandeira | `A1`, `FF2`, `F1` | `FF2` pôs bandeira em F2; `F1` abriu a casa F1 |

**Contagem das minas em vários sorteios:** com as sementes 1 a 30, um script em Python leu o tabuleiro revelado na derrota e conferiu que, em todos, há exatamente 20 minas, nenhuma no 3×3 de A1, e o número de cada casa é igual à quantidade de minas vizinhas.

## Vídeo

[Demonstração do Campo Minado com Drone (Google Drive)](https://drive.google.com/file/d/1z5W36PlzEAou_zUJboANbfoUu192t9Ys/view?usp=share_link)

## Participação dos integrantes

| Integrante | Contribuição |
|-|-|
| Rafael Augusto | Estrutura inicial do repositório; vetor de estado e impressão do tabuleiro; geração das minas com a contagem das vizinhas |
| Arthur Sampaio | Representação das minas com valores negativos; leitura e validação da jogada; abertura em massa |
| Guilherme Flaulines | Bandeiras; drone; primeira versão dos casos de teste |
| Rafael Moraes | Proteção do primeiro clique (minas sorteadas fora do 3×3 da primeira jogada); revisão final com apoio de IA: correção das minas, uso da pilha, comando de saída, semente para testes, comentários, testes, documentação e preparo do vídeo demonstrativo|
| Nichollas Soares | Fim de jogo: detecção e tratamento da vitória e da derrota, preparo do vídeo demonstrativo|

## Uso de IA e outras fontes

**Ferramentas e fontes:**

- **Claude Code** (modelo Claude Opus 5.5, da Anthropic), usado no VS Code na etapa final do projeto.
- Não foram reutilizados códigos ou recursos de terceiros.

**Finalidade:** o jogo (tabuleiro, sorteio das minas, leitura das jogadas, abertura em massa, bandeiras, drone e fim de jogo) foi implementado pelo grupo. Depois disso, a IA foi usada para revisar o código em busca de erros, conferir o código contra os requisitos do enunciado, executar testes no MARS e redigir a documentação.

**O que foi aproveitado da IA:**

| Sugestão | O que foi feito |
|-|-|
| Correção do valor das minas (detalhada abaixo) | Aproveitada: `li $t4,-9` passou a `li $t4,-10` (linha 272) |
| Remover `lb $t0,mapa($s1)` em `jogada_bandeira`, cujo valor nunca era usado | Aproveitada |
| O código não usava a pilha, que é requisito | Criado `expandir_e_conferir`, que junta a abertura em massa e a conferência da vitória (antes repetidas em dois lugares) e guarda `$ra` na pilha |
| Não havia forma de encerrar além de vencer ou perder | Criado o comando `S` |
| Testes não reproduzíveis por causa do sorteio | Criada a variável `semente` (syscall 40) |
| Comentários nos procedimentos e o texto deste README | Aproveitados, revisados pelo grupo |

**Sugestão relevante: o valor das minas.** Na versão anterior, cada mina era gravada como −9 e o laço de contagem somava 1 também na própria casa, deixando-a em −8. Cada mina vizinha sorteada depois somava mais 1. Se as 8 vizinhas de uma mina fossem minas sorteadas depois dela, o valor chegava a 0. A mina passava a valer como casa sem minas vizinhas: abri-la não fazia o jogador perder, e a abertura em massa ainda abria as minas vizinhas.

**Como a correção foi verificada (rastreamento manual × execução):**

1. **Rastreamento manual** do valor de I5 (`mapa[72]`) quando I5 é a primeira mina e as 8 vizinhas vêm em seguida:

   | Passo | Versão antiga | Versão nova |
   |-|-|-|
   | Mina gravada em I5 | −9 | −10 |
   | Laço soma 1 na própria casa | −8 | −9 |
   | Minas H4, I4, J4, H5, J5, H6, I6 e J6 (+1 cada) | −7, −6, −5, −4, −3, −2, −1, **0** | −8, −7, −6, −5, −4, −3, −2, **−1** |
   | `bltz` reconhece como mina? | Não | Sim |

2. **Execução no MARS:** em duas cópias de teste, o sorteio foi trocado por uma lista fixa de posições (I5, depois as 8 vizinhas, depois 11 minas na linha 8), uma com −9 e outra com −10. Com as entradas `FP1`, `A1`, `I5`:
   - Versão antiga: I5 apareceu como `.`, a abertura em massa abriu as 8 minas vizinhas e o jogo continuou. No fim, a memória em `mapa[72]` (endereço 0x10010064) tinha o byte **0x00 = 0**.
   - Versão nova: "BOOM! Voce perdeu." e, na memória, **0xFF = −1**.

   Os valores medidos batem com o rastreamento manual.
3. **Testes da versão final:** os três casos e os testes complementares da seção [Testes](#testes), e a conferência dos números em 30 sorteios.

## Limitações conhecidas

- Só são aceitas letras maiúsculas e entradas sem espaços. Qualquer outra entrada mostra "Jogada invalida".
- O tamanho do tabuleiro (8×16) e o número de minas (20) são fixos no código.
- A abertura em massa não abre casas com bandeira. Uma casa segura marcada por engano precisa ter a bandeira removida e ser aberta manualmente.
- Uma bandeira colocada pelo drone pode ser removida pelo jogador; se ele abrir a casa depois, perde.
- Não há contador de minas restantes nem cronômetro.
- Ao fim da partida o programa encerra; para jogar de novo é preciso executá-lo outra vez.
- Depende das syscalls 40 e 42 do MARS e não funciona em outros simuladores.
