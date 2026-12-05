# Ficha técnica

## Objetivo

Implementar o Campo Minado em Assembly MIPS, para rodar no simulador MARS, com uma mecânica a mais: um drone de reconhecimento que o jogador usa uma vez por partida. O drone analisa uma região 3×3, abre as casas seguras e marca as minas com bandeira.

O jogo tem um tabuleiro de 8 linhas por 16 colunas (128 casas), com 20 minas e 108 casas seguras. A primeira jogada é sempre segura, e abrir uma casa sem minas vizinhas abre automaticamente a região em volta.

## Organização da lógica

O programa é um laço principal (`jogo`) que se repete até a partida acabar:

1. Imprime o tabuleiro (`imprimir_tabuleiro`).
2. Lê e valida a jogada (`ler_jogada`). Se ela for inválida, imprime "Jogada invalida" e volta ao passo 1.
3. Desvia conforme o tipo de jogada:
   - **Abrir (`jogada_abrir`):** recusa a jogada se a casa não estiver fechada. Na primeira abertura, sorteia as minas (`colocar_minas`). Depois abre a casa e, se for mina, vai para `perdeu`. Se não for, faz a abertura em massa (`abrir_em_massa`) e confere a vitória (`contar_abertas`).
   - **Bandeira (`jogada_bandeira`):** recusa a jogada se a casa estiver aberta. Caso contrário, alterna entre fechada e bandeira.
   - **Drone (`jogada_drone`):** recusa a jogada se as minas ainda não foram sorteadas. Se o drone já foi usado, imprime "Drone ja usado". Se não, gasta o drone, revela a região (`usar_drone`), faz a abertura em massa e confere a vitória.
4. **Fim de jogo:** em `perdeu`, todas as casas são abertas, o tabuleiro é impresso com as minas como `*` e aparece a mensagem de derrota. Em `venceu`, o tabuleiro é impresso com a mensagem de vitória. Nos dois casos o programa encerra com a syscall 10.

## Estruturas de dados

| Rótulo | Tipo | Conteúdo |
|-|-|-|
| `mapa` | 128 bytes | O que existe em cada casa. Um valor negativo é mina; um valor de 0 a 8 é o número de minas vizinhas. |
| `estado` | 128 bytes | O que o jogador vê em cada casa: 0 = fechada, 1 = aberta, 2 = bandeira. |
| `buffer` | 16 bytes | Texto digitado pelo jogador (syscall 8). |
| `minas_prontas` | word | 0 antes da primeira abertura e 1 depois que as minas foram sorteadas. |
| `drones` | word | Quantos drones ainda restam (começa em 1). |
| Strings `.asciiz` | — | Cabeçalho do tabuleiro e mensagens ao jogador. |

**Indexação.** O tabuleiro é guardado como um vetor de 128 posições, linha por linha. O índice de uma casa é `linha * 16 + coluna`, com linha de 0 a 7 e coluna de 0 a 15. Como 16 é potência de 2, as conversões usam deslocamentos e máscara:

- índice → linha: `srl indice, 4`
- índice → coluna: `andi indice, 15`
- linha e coluna → índice: `sll linha, 4` seguido de `add` com a coluna

**Minas negativas.** Para marcar uma mina, `colocar_minas` grava −10 na casa e soma 1 em todas as casas do 3×3 em volta, inclusive nela mesma. Assim, os números das casas seguras são calculados enquanto as minas são sorteadas, sem uma segunda varredura. Uma mina começa em −10, ganha +1 dela mesma e no máximo +8 das vizinhas, então continua negativa (no máximo −1). Por isso basta um `bltz` para saber se uma casa é mina.

## Procedimentos

| Procedimento | Entrada | Saída | Função |
|-|-|-|-|
| `imprimir_tabuleiro` | — | — | Imprime o cabeçalho e as 8 linhas, escolhendo o símbolo de cada casa a partir de `estado` e `mapa`. |
| `ler_jogada` | — | `$v0` = tipo (0 abrir, 1 bandeira, 2 drone, −1 inválida); `$v1` = índice da casa | Lê a linha digitada e confere o prefixo, a coluna (A–P), a linha (1–8) e o tamanho da entrada. |
| `colocar_minas` | `$a0` = índice da primeira jogada | — | Sorteia 20 minas com a syscall 42, sem repetir casas e evitando o 3×3 da primeira jogada, e atualiza a contagem das vizinhas. |
| `abrir_em_massa` | — | — | Para cada casa aberta com valor 0, abre as vizinhas fechadas. Repete a varredura até que nenhuma casa nova seja aberta. |
| `contar_abertas` | — | `$v0` = número de casas abertas | Usado para detectar a vitória (108 casas abertas). |
| `usar_drone` | `$a0` = índice do centro | — | No 3×3 em volta do centro, respeitando as bordas, abre as casas seguras e marca as minas com bandeira. |

Nenhum procedimento chama outro. Por isso não é preciso salvar `$ra` na pilha. Os procedimentos usam só registradores `$t`, e o laço principal guarda o que precisa manter entre chamadas em `$s0` (tipo da jogada), `$s1` (índice da casa) e `$s2` (estado da casa).

## Requisitos técnicos no código

- **Vetores na memória:** `mapa` e `estado`, acessados byte a byte com `lb`/`sb` (com sinal, por causa das minas negativas).
- **Aritmética de bits:** `sll`, `srl` e `andi` para converter entre índice e linha/coluna.
- **Laços:** varredura do tabuleiro, percurso do 3×3 vizinho com dois laços aninhados de −1 a +1, sorteio com nova tentativa e abertura em massa repetida até nada mudar.
- **Desvios condicionais:** `beq`, `bne`, `beqz`, `bnez`, `bltz`, `bgez`, `blez` e as pseudoinstruções `blt`, `bgt`, `ble`, `bge`.
- **Procedimentos:** chamados com `jal` e retornando com `jr $ra`, com parâmetros em `$a0` e retornos em `$v0`/`$v1`.
- **Syscalls:** 1, 4 e 11 para saída, 8 para ler a jogada, 42 para sortear as minas e 10 para encerrar.
- **Validação de entrada:** comparação dos caracteres ASCII com os limites `'A'`–`'P'` e `'1'`–`'8'` e conversão para índice subtraindo `'A'` e `'1'`.

## Contribuição dos integrantes

Levantada a partir do histórico de commits do repositório:

| Integrante | Contribuição |
|-|-|
| Rafael Augusto | Estrutura inicial do repositório; vetor de estado e impressão do tabuleiro; geração das minas com a contagem das vizinhas. |
| Arthur Sampaio | Representação das minas com valores negativos; leitura e validação da jogada; abertura em massa. |
| Guilherme Flaulines | Bandeiras; drone; documento de testes. |
| Rafael Moraes | Proteção do primeiro clique (minas sorteadas fora do 3×3 da primeira jogada); revisão final do código e da documentação. |
| Nichollas Soares | Fim de jogo: detecção e tratamento da vitória e da derrota. |

## Feedback recebido

_(a preencher com o feedback recebido do professor ou dos colegas, e com o que foi alterado por causa dele)_
