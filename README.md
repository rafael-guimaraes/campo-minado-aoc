# Campo Minado

Campo Minado em Assembly MIPS para o simulador MARS, com um drone de reconhecimento que pode ser usado uma vez por partida.

## Integrantes
Arthur Sampaio, Guilherme Flaulines, Nichollas Soares, Rafael Augusto, Rafael Moraes

## Execução

1. Abrir `src/main.asm` no MARS.
2. Montar o programa (`Run > Assemble` ou F3).
3. Executar (`Run > Go` ou F5).
4. Digitar as jogadas no painel **Run I/O**, uma por linha, e confirmar com Enter.

Também é possível executar pela linha de comando:

```
java -jar Mars4_5.jar nc src/main.asm
```

## Versão e configurações do MARS

- **Versão:** MARS 4.5.
- **Configurações:** as padrões do MARS. O código usa pseudoinstruções (`li`, `la`, `blt`, `bgt`, `ble`, `bge`, `move` e acesso do tipo `lb $t0,mapa($t1)`), então a opção *Permit extended (pseudo) instructions and formats* precisa estar ligada (ela já vem ligada). A opção *Delayed branching* deve ficar desligada (padrão).
- **Syscalls usadas:** 1 (imprimir inteiro), 4 (imprimir string), 8 (ler string), 10 (encerrar), 11 (imprimir caractere) e 42 (inteiro aleatório em um intervalo). A syscall 42 é própria do MARS, por isso o programa não roda no SPIM/QtSPIM.

## Comandos

O tabuleiro tem 8 linhas (1 a 8) e 16 colunas (A a P). As jogadas são digitadas em **letras maiúsculas e sem espaços**.

| Comando | Exemplo | Ação |
|-|-|-|
| `<coluna><linha>` | `C5` | Abre a casa |
| `F<coluna><linha>` | `FC5` | Coloca ou remove uma bandeira na casa |
| `D<coluna><linha>` | `DC5` | Usa o drone na região 3×3 centrada na casa: abre as casas seguras e marca as minas com bandeira |

Como `F` e `D` também são colunas, `F1` abre a casa F1 e `FF1` coloca uma bandeira em F1.

Símbolos do tabuleiro:

| Símbolo | Significado |
|-|-|
| `#` | Casa fechada |
| `F` | Bandeira |
| `.` | Casa aberta sem minas vizinhas |
| `1` a `8` | Casa aberta com esse número de minas vizinhas |
| `*` | Mina (aparece só quando o jogador perde) |

Regras:

- O tabuleiro tem 20 minas. Elas são sorteadas na primeira abertura, fora do 3×3 em volta da casa escolhida, então a primeira jogada nunca perde e sempre abre uma região.
- Abrir uma casa sem minas vizinhas abre as vizinhas automaticamente, e isso se repete enquanto surgirem casas sem minas vizinhas.
- O drone só pode ser usado depois da primeira abertura e apenas uma vez por partida.
- O jogador vence ao abrir as 108 casas seguras e perde ao abrir uma mina.

## Limitações

- Só são aceitas letras maiúsculas e entradas sem espaços. Qualquer outra entrada mostra "Jogada invalida" e pede uma nova jogada.
- O tamanho do tabuleiro (8×16) e o número de minas (20) são fixos no código.
- A abertura automática não abre casas com bandeira. Se o jogador marcar uma casa segura por engano, precisa remover a bandeira e abri-la manualmente.
- Uma bandeira colocada pelo drone pode ser removida pelo jogador. Se ele abrir a casa depois disso, perde.
- Não há contador de minas restantes nem cronômetro.
- Ao fim da partida o programa encerra. Para jogar de novo é preciso executá-lo outra vez.
- Depende da syscall 42 do MARS e não funciona em outros simuladores.

## Vídeo

_(link do vídeo a preencher)_
