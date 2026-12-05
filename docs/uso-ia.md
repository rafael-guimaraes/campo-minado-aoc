# Uso de IA

## Ferramentas

- **Claude Code** (modelo Claude Opus 5.5, da Anthropic), usado dentro do VS Code.

## Finalidade

A IA foi usada na etapa final do projeto, depois que o jogo já estava implementado pelo grupo, para:

1. Revisar o `src/main.asm` em busca de erros de lógica.
2. Corrigir os problemas encontrados na revisão.
3. Executar o programa no MARS para testar as correções.
4. Ajudar a redigir o `README.md`, a `docs/ficha-tecnica.md` e este documento, a partir do código e do histórico de commits.

O jogo (tabuleiro, sorteio das minas, leitura das jogadas, abertura em massa, bandeiras, drone e fim de jogo) foi implementado pelo grupo antes dessa etapa.

## Exemplo de uso

**Pedido:** "esse projeto deveria ser um campo minado com drone em assembly mips. valide se esta tudo certo e funcionando"

**Resposta da IA (resumo):** a lógica do jogo e do drone estava correta, mas havia um bug raro no sorteio das minas. Em `colocar_minas`, a mina recebia −9 e o laço de contagem somava 1 também na própria casa, deixando-a em −8. Cada mina vizinha sorteada depois somava mais 1. Se as 8 vizinhas de uma mina fossem minas sorteadas depois dela, o valor chegava a 0. A mina passaria a aparecer como casa vazia, abri-la não faria o jogador perder, e o sorteio poderia escolher a mesma casa de novo e contar a mina duas vezes nas vizinhas.

**Correção aplicada:** a mina passou a ser gravada como −10, então o maior valor possível é −1 e o teste `bltz` sempre a reconhece. A IA também removeu uma instrução sem efeito em `jogada_bandeira` (`lb $t0,mapa($s1)`, cujo valor nunca era usado).

## Verificação realizada

- A IA leu o código inteiro e conferiu cada procedimento: leitura e validação da jogada, sorteio das minas, abertura em massa, bandeira, drone, contagem para a vitória e derrota.
- Depois das correções, a IA executou o programa no MARS 4.5 pela linha de comando (`java -jar Mars4_5.jar nc src/main.asm`), mandando as jogadas pela entrada padrão:
  - **Casos 1, 2 e 3 de `docs/testes.md`:** todos se comportaram como esperado. Nessa execução o drone em P8 encontrou uma mina e a marcou com `F`, o que não tinha aparecido nos testes anteriores.
  - **Tabuleiro e números:** os testes de derrota e vitória usaram cópias do programa com semente fixa no sorteio (syscall 40), para que o mesmo tabuleiro pudesse ser repetido. O `src/main.asm` não foi alterado para isso. Em 20 sementes, um script em Python leu o tabuleiro revelado na derrota e conferiu que havia exatamente 20 minas, que nenhuma estava no 3×3 da primeira jogada e que o número de cada casa batia com as minas vizinhas. Todas passaram.
  - **Vitória:** em 5 sementes, abrir só as casas seguras terminou em "Voce venceu!". Também foi testada a vitória quando as últimas casas seguras são abertas pelo drone.
  - **Casos complementares:** o drone marcou minas com `F`, e remover essa bandeira e abrir a casa terminou em derrota. Uma bandeira em casa segura não foi aberta pela expansão.
- O grupo conferiu as correções feitas no código.
