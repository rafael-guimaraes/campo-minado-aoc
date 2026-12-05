# Testes



&#x20; Tabuleiro de 8 linhas (1 – 8) e 16 colunas (A – P), que formam 128 casas compostas por 20 minas e 108 casas seguras. As minas são sorteadas na primeira abertura ("syscall 42" do MARS), então as posições e os números variam a cada execução. Por isso, os resultados esperados descrevem comportamentos que valem em qualquer tipo de sorteio.



* ## **Comandos:**



**(maiúsculas e sem espaços)**

|Comando|Ação|
|-|-|
|"A1"|abre a casa da coluna A, linha 1|
|"FA1"|coloca ou remove bandeira em A1|
|"DA1"|aciona o drone na região 3×3 centrada em A1 (**uso único**)|



## 

* ## **Símbolos:**



"#" fechada

"F" bandeira

"." aberta sem minas vizinhas

"1" – "8" minas vizinhas

"\*" mina (revelada na derrota).







* ## **Caso 1 - Funcionamento normal:**



**Objetivo:** verificar bandeira, primeira abertura segura com expansão em massa e uso do drone.



**Entradas (em ordem):**

|#|Entrada|Ação|
|-|-|-|
|1|"FP8"|marca "P8" com bandeira|
|2|"FP8"|remove a bandeira de "P8"|
|3|"A1"|primeira abertura|
|4|"DP8"|aciona o drone em torno de "P8"|



**Resultado esperado:**

* Entrada 1: "P8" passa a exibir "F".
* Entrada 2: "P8" volta a exibir "#".
* Entrada 3: as 20 minas são sorteadas fora do 3×3 ao redor de "A1", e então "A1" exibe "." . Suas vizinhas são abertas automaticamente, e a expansão se repete enquanto surgirem casas "." . O jogo continua e pede uma nova jogada ao usuário.
* Entrada 4: em "O7", "P7", "O8" e "P8", as casas seguras são abertas e as minas ficam marcadas com "F".



**Resultado observado:**

* Entrada 1: "P8" passou a exibir "F".
* Entrada 2: "P8" voltou a exibir "#" e o tabuleiro ficou totalmente fechado de novo.
* Entrada 3: "A1" foi aceita e exibiu ".". As casas "B1" e "A2" também ficaram "." e a expansão abriu o restante da vizinhança: "C1" = 1, "B2" = 1, "C2" = 2, "A3" = 1 e "B3" = 2. O jogo continuou pedindo nova jogada.
* Entrada 4: o drone em torno de "P8" abriu "O7", "P7", "O8" e "P8", todas com ".". Como nenhuma delas tinha mina, nenhuma "F" apareceu e disparou uma expansão em massa grande no canto inferior direito, abrindo uma área que vai de "O2"/"P2" até "M5"–"M8" (casas "." no interior e números 1 e 2 na borda da região aberta).
* Resultado conforme o esperado. Neste sorteio a região do drone não tinha minas, então a marcação com "F" não foi exercitada neste caso.





* ## **Caso 2 — Entradas inválidas:**



**Objetivo:** verificar a validação de formato, intervalo e estado das casas.



**Entradas (em ordem):**

|#|Entrada|Motivo da rejeição esperada|
|-|-|-|
|1|"Q1"|coluna fora de A – P|
|2|"A9"|linha fora de 1 – 8|
|3|"a1"|minúscula não é aceita|
|4|"A 1"|contém espaço|
|5|"XA1"|prefixo de comando inexistente|
|6|"DA1"|drone antes da primeira abertura (minas ainda não sorteadas)|
|7|"FA1" e depois "A1"|abrir casa com bandeira|
|8|"FA1" (remove) e "A1"|entrada válida: abre a casa|
|9|"A1"|casa já aberta|
|10|"FA1"|bandeira em casa já aberta|



**Resultado esperado:**

* Entradas 1 a 6, o "A1" da 7, a 9 e a 10: o programa imprime "Jogada invalida", reexibe o tabuleiro **sem alterações** e pede nova jogada.
* Entrada 7: o "FA1" é aceito (casa vira "F") e o "A1" seguinte é rejeitado.
* Entrada 8: o "FA1" remove a bandeira e o "A1" é aceito, abrindo a região inicial.
* O programa não encerra em nenhuma jogada inválida.



**Resultado observado:**

* Entradas 1 a 6 ("Q1", "A9", "a1", "A 1", "XA1" e "DA1"): todas exibiram "Jogada invalida" e o tabuleiro continuou completamente fechado, sem alterações.
* Entrada 7: "FA1" foi aceita e "A1" passou a exibir "F". O "A1" seguinte exibiu "Jogada invalida" e a bandeira foi mantida.
* Entrada 8: "FA1" removeu a bandeira ("A1" voltou a "#") e o "A1" seguinte foi aceito, abrindo a região inicial: "A1" a "D1", "A2", "B2" e "A3" a "A4" com ".", e as bordas com números (por exemplo "E1" = 1 e "E2" = 4).
* Entrada 9 ("A1" de novo): "Jogada invalida", tabuleiro inalterado.
* Entrada 10 ("FA1" em casa aberta): "Jogada invalida", tabuleiro inalterado.
* O programa não encerrou em nenhuma jogada inválida e continuou pedindo nova jogada. Resultado conforme o esperado.



* ## **Caso 3 — Situação limite:**



**Objetivo:** verificar o drone em um canto do tabuleiro (limites de borda) e a regra de uso único.



**Entradas (em ordem):**

|#|Entrada|Ação|
|-|-|-|
|1|"A1"|primeira abertura|
|2|"DP8"|drone no canto inferior direito|
|3|"DP8"|segunda tentativa de uso do drone|



**Resultado esperado:**

* Entrada 2: o drone analisa apenas "O7", "P7", "O8" e "P8", ignorando as posições fora do tabuleiro, sem erro. Casas seguras são abertas (com expansão, se alguma for ".") e minas são marcadas com "F".
* Entrada 3: o programa imprime "Drone ja usado", não executa o drone de novo e a partida continua.



**Resultado observado:**

* Entrada 1: "A1" foi aceita e abriu uma região no topo do tabuleiro: "A1" a "I1" com ".", "J1" = 1 e parte das linhas 2 e 3 com números.
* Entrada 2: o drone em "P8" abriu apenas as casas do canto inferior direito, sem erro: "O7" = 1, "P7" = ".", "O8" = "." e "P8" = ".". Como "P7" e "O8" eram ".", a expansão abriu também "O6" = 2, "P6" = 1, "N7" = 1, "N8" = ".", "M7" = 2 e "M8" = 1. Nenhuma "F" apareceu, pois não havia minas nessa região.
* Entrada 3: o programa imprimiu "Drone ja usado", o tabuleiro permaneceu igual ao da entrada anterior e a partida continuou.
* Resultado conforme o esperado. Assim como no Caso 1, a região do drone não continha minas neste sorteio.

## 

* ## **Casos complementares (fim de partida)**



|Situação|Entradas / ações|Resultado esperado|
|-|-|-|
|Derrota|"A1", depois abrir uma mina (ex.: usar "D\[casa]" para achar um "F", remover com "F\[casa] e abrir a casa)|todas as 128 casas são reveladas, minas aparecem como "\*", é impressa "BOOM! Voce perdeu." e o programa encerra.|
|Vitória|abrir todas as 108 casas seguras|tabuleiro final com minas fechadas ou com "F", é impressa "Voce venceu!" e o programa encerra|
|Bandeira × expansão|"FB2", "A1"|"B2" é segura, mas a expansão não a abre: ela continua como "F"|
|Colunas `F` e `D`|"F1"|lido como abrir a casa "F1" (não é bandeira); a bandeira em "F1" é "FF1"|



